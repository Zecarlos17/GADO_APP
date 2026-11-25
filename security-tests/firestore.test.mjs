// Testes de permissões com contas e documentos fictícios no emulador local.
// assertSucceeds verifica operações permitidas; assertFails verifica bloqueios.
import { after, before, beforeEach, test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'demo-gadoapp-seguranca';
const VENDEDOR = 'vendedor';
const COMPRADOR = 'comprador';
const TERCEIRO = 'terceiro';
const ANUNCIO_ID = 'anuncio-1';
const CONVERSA_ID = ANUNCIO_ID + '_' + COMPRADOR + '_' + VENDEDOR;
let environment;

function db(uid) {
  return uid
    ? environment.authenticatedContext(uid, {
        email: uid + '@example.test',
      }).firestore()
    : environment.unauthenticatedContext().firestore();
}

function profile(uid = VENDEDOR) {
  return {
    nome: 'Pessoa',
    sobrenome: 'Teste',
    nomeCompleto: 'Pessoa Teste',
    email: uid + '@example.test',
    telefone: '11999999999',
    tipoConta: uid === VENDEDOR ? 'vendedor' : 'comprador',
    criadoEm: Timestamp.fromMillis(1_700_000_000_000),
  };
}

function anuncio(overrides = {}) {
  return {
    titulo: 'Novilha de teste',
    categoria: 'Bovinos',
    raca: 'Nelore',
    sexo: 'Fêmea',
    idade: 24,
    peso: 400,
    preco: 5000,
    localizacao: 'Cidade de teste',
    descricao: 'Anúncio fictício para validar as regras.',
    usuarioId: VENDEDOR,
    ativo: true,
    versaoSeguranca: 1,
    criadoEm: Timestamp.fromMillis(1_700_000_000_000),
    ...overrides,
  };
}

function conversa(overrides = {}) {
  return {
    participantes: [COMPRADOR, VENDEDOR],
    compradorId: COMPRADOR,
    vendedorId: VENDEDOR,
    anuncioId: ANUNCIO_ID,
    anuncioTitulo: 'Novilha de teste',
    ultimaMensagem: '',
    ultimaMensagemEm: null,
    criadoEm: Timestamp.fromMillis(1_700_000_000_000),
    atualizadoEm: Timestamp.fromMillis(1_700_000_000_000),
    ...overrides,
  };
}

async function seed(entries) {
  await environment.withSecurityRulesDisabled(async (context) => {
    const batch = writeBatch(context.firestore());
    for (const [path, value] of Object.entries(entries)) {
      batch.set(doc(context.firestore(), path), value);
    }
    await batch.commit();
  });
}

async function seedConversa() {
  await seed({
    ['anuncios/' + ANUNCIO_ID]: anuncio(),
    ['conversas/' + CONVERSA_ID]: conversa(),
  });
}

async function sendMessage(
  uid,
  {
    texto = 'Olá, mensagem de teste.',
    remetenteId = uid,
    destinatarioId = uid === COMPRADOR ? VENDEDOR : COMPRADOR,
  } = {},
) {
  const firestore = db(uid);
  const conversaRef = doc(firestore, 'conversas', CONVERSA_ID);
  const mensagemRef = doc(collection(conversaRef, 'mensagens'));
  const batch = writeBatch(firestore);
  batch.set(mensagemRef, {
    texto,
    remetenteId,
    destinatarioId,
    criadoEm: serverTimestamp(),
  });
  batch.update(conversaRef, {
    ultimaMensagemId: mensagemRef.id,
    ultimaMensagem: texto,
    ultimaMensagemEm: serverTimestamp(),
    atualizadoEm: serverTimestamp(),
  });
  return batch.commit();
}

before(async () => {
  setLogLevel('silent');
  const rules = await readFile(
    new URL('../firestore.rules', import.meta.url),
    'utf8',
  );
  environment = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: '127.0.0.1',
      port: 8089,
      rules,
    },
  });
});

beforeEach(async () => {
  await environment.clearFirestore();
});

after(async () => {
  if (environment) await environment.cleanup();
});

test('chat: prévia sem mensagem é negada', async () => {
  await seedConversa();
  await assertFails(updateDoc(doc(db(COMPRADOR), 'conversas', CONVERSA_ID), {
    ultimaMensagemId: 'inexistente',
    ultimaMensagem: 'Texto falso',
    ultimaMensagemEm: serverTimestamp(),
    atualizadoEm: serverTimestamp(),
  }));
});

test('chat: mensagem sem atualização da prévia é negada', async () => {
  await seedConversa();
  await assertFails(setDoc(doc(db(COMPRADOR), 'conversas', CONVERSA_ID, 'mensagens', 'solta'), {
    texto: 'Sem prévia', remetenteId: COMPRADOR, destinatarioId: VENDEDOR,
    criadoEm: serverTimestamp(),
  }));
});

test('chat: texto divergente no mesmo batch é negado', async () => {
  await seedConversa();
  const firestore = db(COMPRADOR);
  const ref = doc(firestore, 'conversas', CONVERSA_ID);
  const batch = writeBatch(firestore);
  batch.set(doc(ref, 'mensagens', 'nova'), {
    texto: 'Original', remetenteId: COMPRADOR, destinatarioId: VENDEDOR,
    criadoEm: serverTimestamp(),
  });
  batch.update(ref, {ultimaMensagemId: 'nova', ultimaMensagem: 'Adulterada',
    ultimaMensagemEm: serverTimestamp(), atualizadoEm: serverTimestamp()});
  await assertFails(batch.commit());
});

test('chat: reutilizar mensagem antiga para alterar prévia é negado', async () => {
  await seedConversa();
  await assertSucceeds(sendMessage(COMPRADOR));
  const ref = doc(db(COMPRADOR), 'conversas', CONVERSA_ID);
  const snapshot = await getDoc(ref);
  await assertFails(updateDoc(ref, {
    ultimaMensagemId: snapshot.data().ultimaMensagemId,
    ultimaMensagem: snapshot.data().ultimaMensagem,
    ultimaMensagemEm: serverTimestamp(), atualizadoEm: serverTimestamp(),
  }));
});

test('chat: mensagem nova atualiza prévia de conversa antiga atomicamente', async () => {
  await seedConversa();
  await assertSucceeds(sendMessage(VENDEDOR, {texto: 'Resposta real'}));
  const ref = doc(db(VENDEDOR), 'conversas', CONVERSA_ID);
  const preview = (await getDoc(ref)).data();
  const message = (await getDoc(doc(ref, 'mensagens', preview.ultimaMensagemId))).data();
  assert.equal(preview.ultimaMensagem, message.texto);
  assert.equal(preview.ultimaMensagemEm.toMillis(), message.criadoEm.toMillis());
});

test('cadastro: grava perfil privado e nome público no mesmo batch', async () => {
  const firestore = db(VENDEDOR);
  const batch = writeBatch(firestore);
  batch.set(doc(firestore, 'usuarios', VENDEDOR), {
    ...profile(),
    criadoEm: serverTimestamp(),
  });
  batch.set(doc(firestore, 'usuarios_publicos', VENDEDOR), {
    nomeCompleto: 'Pessoa Teste',
  });
  await assertSucceeds(batch.commit());
  const snapshot = await assertSucceeds(
    getDoc(doc(firestore, 'usuarios', VENDEDOR)),
  );
  assert.equal(snapshot.data().email, VENDEDOR + '@example.test');
});

test('perfil: o dono lê os próprios dados privados', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertSucceeds(getDoc(doc(db(VENDEDOR), 'usuarios', VENDEDOR)));
});

test('perfil: outra conta não lê telefone e e-mail privados', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertFails(getDoc(doc(db(COMPRADOR), 'usuarios', VENDEDOR)));
});

test('perfil: pessoa deslogada não lê dados privados', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertFails(getDoc(doc(db(), 'usuarios', VENDEDOR)));
});

test('perfil: enumeração de usuários privados é negada', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertFails(getDocs(collection(db(VENDEDOR), 'usuarios')));
});

test('perfil público: outra conta lê somente o nome', async () => {
  await seed({
    ['usuarios_publicos/' + VENDEDOR]: { nomeCompleto: 'Pessoa Teste' },
  });
  const snapshot = await assertSucceeds(
    getDoc(doc(db(COMPRADOR), 'usuarios_publicos', VENDEDOR)),
  );
  assert.deepEqual(snapshot.data(), { nomeCompleto: 'Pessoa Teste' });
});

test('perfil público: adicionar e-mail ao documento é negado', async () => {
  await assertFails(
    setDoc(doc(db(VENDEDOR), 'usuarios_publicos', VENDEDOR), {
      nomeCompleto: 'Pessoa Teste',
      email: VENDEDOR + '@example.test',
    }),
  );
});

test('cadastro: campo extra admin é negado', async () => {
  await assertFails(
    setDoc(doc(db(VENDEDOR), 'usuarios', VENDEDOR), {
      ...profile(),
      criadoEm: serverTimestamp(),
      admin: true,
    }),
  );
});

test('cadastro: criar perfil usando UID de outra conta é negado', async () => {
  await assertFails(
    setDoc(doc(db(COMPRADOR), 'usuarios', VENDEDOR), {
      ...profile(COMPRADOR),
      criadoEm: serverTimestamp(),
    }),
  );
});

test('perfil: dono atualiza seus campos previstos', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertSucceeds(
    updateDoc(doc(db(VENDEDOR), 'usuarios', VENDEDOR), {
      nomeCompleto: 'Pessoa Atualizada',
      telefone: '11888888888',
      localizacao: 'Outra cidade',
    }),
  );
});

test('perfil: outra conta não altera dados do dono', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertFails(
    updateDoc(doc(db(COMPRADOR), 'usuarios', VENDEDOR), {
      nomeCompleto: 'Alterado por terceiro',
    }),
  );
});

test('perfil: mesmo o dono não pode adicionar admin', async () => {
  await seed({ ['usuarios/' + VENDEDOR]: profile() });
  await assertFails(
    updateDoc(doc(db(VENDEDOR), 'usuarios', VENDEDOR), { admin: true }),
  );
});

test('anúncio: proprietário publica documento válido', async () => {
  await assertSucceeds(
    setDoc(doc(db(VENDEDOR), 'anuncios', ANUNCIO_ID), {
      ...anuncio(),
      criadoEm: serverTimestamp(),
    }),
  );
});

test('anúncio: publicação deslogada é negada', async () => {
  await assertFails(
    setDoc(doc(db(), 'anuncios', ANUNCIO_ID), {
      ...anuncio(),
      criadoEm: serverTimestamp(),
    }),
  );
});

test('anúncio: forjar proprietário diferente do usuário é negado', async () => {
  await assertFails(
    setDoc(doc(db(COMPRADOR), 'anuncios', ANUNCIO_ID), {
      ...anuncio(),
      criadoEm: serverTimestamp(),
    }),
  );
});

test('anúncio: reintroduzir e-mail privado na publicação é negado', async () => {
  await assertFails(
    setDoc(doc(db(VENDEDOR), 'anuncios', ANUNCIO_ID), {
      ...anuncio(),
      usuarioEmail: VENDEDOR + '@example.test',
      criadoEm: serverTimestamp(),
    }),
  );
});

test('feed: usuários logados consultam anúncios ativos com versão segura', async () => {
  await seed({
    ['anuncios/' + ANUNCIO_ID]: anuncio(),
    'anuncios/inativo': anuncio({ ativo: false }),
  });
  const snapshot = await assertSucceeds(
    getDocs(
      query(
        collection(db(COMPRADOR), 'anuncios'),
        where('ativo', '==', true),
        where('versaoSeguranca', '==', 1),
      ),
    ),
  );
  assert.deepEqual(snapshot.docs.map((item) => item.id), [ANUNCIO_ID]);
});

test('feed: pessoa deslogada não lê anúncio nem consulta a coleção', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  const firestore = db();
  await assertFails(getDoc(doc(firestore, 'anuncios', ANUNCIO_ID)));
  await assertFails(
    getDocs(
      query(
        collection(firestore, 'anuncios'),
        where('ativo', '==', true),
        where('versaoSeguranca', '==', 1),
      ),
    ),
  );
});

test('feed: consulta sem restrições de visibilidade é negada', async () => {
  await assertFails(getDocs(collection(db(COMPRADOR), 'anuncios')));
});

test('meus anúncios: consulta por UID do dono inclui anúncio inativo', async () => {
  await seed({
    ['anuncios/' + ANUNCIO_ID]: anuncio(),
    'anuncios/inativo': anuncio({ ativo: false }),
    'anuncios/outro': anuncio({ usuarioId: TERCEIRO }),
  });
  const snapshot = await assertSucceeds(
    getDocs(
      query(
        collection(db(VENDEDOR), 'anuncios'),
        where('usuarioId', '==', VENDEDOR),
      ),
    ),
  );
  assert.deepEqual(
    snapshot.docs.map((item) => item.id).sort(),
    [ANUNCIO_ID, 'inativo'].sort(),
  );
});

test('anúncio: outra conta não altera nem exclui o documento', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  const ref = doc(db(COMPRADOR), 'anuncios', ANUNCIO_ID);
  await assertFails(updateDoc(ref, {
    preco: 1,
    atualizadoEm: serverTimestamp(),
  }));
  await assertFails(deleteDoc(ref));
});

test('anúncio: dono não pode transferir a propriedade pelo cliente', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  await assertFails(
    updateDoc(doc(db(VENDEDOR), 'anuncios', ANUNCIO_ID), {
      usuarioId: COMPRADOR,
      atualizadoEm: serverTimestamp(),
    }),
  );
});

test('anúncio: preço negativo é negado no servidor', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  await assertFails(
    updateDoc(doc(db(VENDEDOR), 'anuncios', ANUNCIO_ID), {
      preco: -1,
      atualizadoEm: serverTimestamp(),
    }),
  );
});

test('legado: e-mail do anúncio antigo fica oculto de outra conta', async () => {
  const legacy = anuncio({ usuarioEmail: VENDEDOR + '@example.test' });
  delete legacy.versaoSeguranca;
  await seed({ 'anuncios/legado': legacy });
  await assertFails(getDoc(doc(db(COMPRADOR), 'anuncios', 'legado')));
  await assertFails(getDoc(doc(db(), 'anuncios', 'legado')));
  await assertSucceeds(getDoc(doc(db(VENDEDOR), 'anuncios', 'legado')));
});

test('legado: só dono migra anúncio removendo e-mail e marcando versão segura', async () => {
  const legacy = anuncio({ usuarioEmail: VENDEDOR + '@example.test' });
  delete legacy.versaoSeguranca;
  await seed({ 'anuncios/legado': legacy });
  const migration = {
    usuarioEmail: deleteField(),
    versaoSeguranca: 1,
    atualizadoEm: serverTimestamp(),
  };
  await assertFails(
    updateDoc(doc(db(COMPRADOR), 'anuncios', 'legado'), migration),
  );
  await assertSucceeds(
    updateDoc(doc(db(VENDEDOR), 'anuncios', 'legado'), migration),
  );
  const snapshot = await assertSucceeds(
    getDoc(doc(db(COMPRADOR), 'anuncios', 'legado')),
  );
  assert.equal(snapshot.data().versaoSeguranca, 1);
  assert.equal(Object.hasOwn(snapshot.data(), 'usuarioEmail'), false);
});

test('chat: primeira abertura lê inexistente e cria conversa canônica', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  const ref = doc(db(COMPRADOR), 'conversas', CONVERSA_ID);
  const missing = await assertSucceeds(getDoc(ref));
  assert.equal(missing.exists(), false);
  await assertSucceeds(setDoc(ref, {
    ...conversa(),
    criadoEm: serverTimestamp(),
    atualizadoEm: serverTimestamp(),
  }));
});

test('chat: ambos os participantes reabrem a conversa existente', async () => {
  await seedConversa();
  await assertSucceeds(getDoc(doc(db(COMPRADOR), 'conversas', CONVERSA_ID)));
  await assertSucceeds(getDoc(doc(db(VENDEDOR), 'conversas', CONVERSA_ID)));
});

test('chat: terceiro e deslogado não leem conversa ou mensagens', async () => {
  await seedConversa();
  await seed({
    ['conversas/' + CONVERSA_ID + '/mensagens/mensagem-1']: {
      texto: 'Mensagem privada',
      remetenteId: COMPRADOR,
      destinatarioId: VENDEDOR,
      criadoEm: Timestamp.fromMillis(1_700_000_000_000),
    },
  });
  for (const uid of [TERCEIRO, undefined]) {
    const firestore = db(uid);
    await assertFails(getDoc(doc(firestore, 'conversas', CONVERSA_ID)));
    await assertFails(
      getDoc(doc(firestore, 'conversas', CONVERSA_ID, 'mensagens', 'mensagem-1')),
    );
  }
});

test('chat: consulta por participantes retorna somente a conversa da conta', async () => {
  await seedConversa();
  const snapshot = await assertSucceeds(
    getDocs(
      query(
        collection(db(COMPRADOR), 'conversas'),
        where('participantes', 'array-contains', COMPRADOR),
      ),
    ),
  );
  assert.deepEqual(snapshot.docs.map((item) => item.id), [CONVERSA_ID]);
  await assertFails(getDocs(collection(db(COMPRADOR), 'conversas')));
});

test('chat: criação com ID não canônico é negada', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  await assertFails(
    setDoc(doc(db(COMPRADOR), 'conversas', 'id-forjado'), {
      ...conversa(),
      criadoEm: serverTimestamp(),
      atualizadoEm: serverTimestamp(),
    }),
  );
});

test('chat: mensagem inicial forjada na criação é negada', async () => {
  await seed({ ['anuncios/' + ANUNCIO_ID]: anuncio() });
  await assertFails(
    setDoc(doc(db(COMPRADOR), 'conversas', CONVERSA_ID), {
      ...conversa(),
      ultimaMensagem: 'Mensagem que nunca foi enviada',
      criadoEm: serverTimestamp(),
      atualizadoEm: serverTimestamp(),
    }),
  );
});

test('chat: comprador e vendedor enviam mensagens nos dois sentidos', async () => {
  await seedConversa();
  await assertSucceeds(sendMessage(COMPRADOR, { texto: 'Tenho interesse.' }));
  await assertSucceeds(sendMessage(VENDEDOR, { texto: 'Está disponível.' }));
  const snapshot = await assertSucceeds(
    getDocs(collection(db(COMPRADOR), 'conversas', CONVERSA_ID, 'mensagens')),
  );
  assert.equal(snapshot.size, 2);
});

test('chat: forjar remetente ou destinatário externo é negado', async () => {
  await seedConversa();
  await assertFails(sendMessage(COMPRADOR, { remetenteId: VENDEDOR }));
  await assertFails(sendMessage(COMPRADOR, { destinatarioId: TERCEIRO }));
});

test('chat: terceiro não pode enviar mensagem na conversa alheia', async () => {
  await seedConversa();
  await assertFails(sendMessage(TERCEIRO, { destinatarioId: VENDEDOR }));
});

test('chat: participante não pode inserir terceiro na conversa', async () => {
  await seedConversa();
  await assertFails(
    updateDoc(doc(db(COMPRADOR), 'conversas', CONVERSA_ID), {
      participantes: [COMPRADOR, TERCEIRO],
      ultimaMensagemEm: serverTimestamp(),
      atualizadoEm: serverTimestamp(),
    }),
  );
});

test('chat: mensagem acima de 2000 caracteres é negada', async () => {
  await seedConversa();
  await assertFails(sendMessage(COMPRADOR, { texto: 'a'.repeat(2001) }));
});

test('chat: mensagens não podem ser editadas ou apagadas pelo cliente', async () => {
  await seedConversa();
  await seed({
    ['conversas/' + CONVERSA_ID + '/mensagens/mensagem-1']: {
      texto: 'Mensagem original',
      remetenteId: COMPRADOR,
      destinatarioId: VENDEDOR,
      criadoEm: Timestamp.fromMillis(1_700_000_000_000),
    },
  });
  const ref = doc(
    db(COMPRADOR), 'conversas', CONVERSA_ID, 'mensagens', 'mensagem-1',
  );
  await assertFails(updateDoc(ref, { texto: 'Mensagem adulterada' }));
  await assertFails(deleteDoc(ref));
});

test('chat: editar título do anúncio não impede mensagem em conversa existente', async () => {
  await seedConversa();
  await assertSucceeds(
    updateDoc(doc(db(VENDEDOR), 'anuncios', ANUNCIO_ID), {
      titulo: 'Título atualizado',
      atualizadoEm: serverTimestamp(),
    }),
  );
  await assertSucceeds(sendMessage(COMPRADOR));
  const snapshot = await assertSucceeds(
    getDoc(doc(db(COMPRADOR), 'conversas', CONVERSA_ID)),
  );
  assert.equal(snapshot.data().anuncioTitulo, 'Novilha de teste');
});
