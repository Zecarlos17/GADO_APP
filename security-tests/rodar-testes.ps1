# Executa os testes no emulador local, sem acessar o banco Firebase online.
$ErrorActionPreference = 'Stop'
# Preserva a configuração Java para restaurá-la ao terminar.
$previousJavaOptions = $env:JAVA_TOOL_OPTIONS
$env:JAVA_TOOL_OPTIONS = '-Duser.language=en -Duser.country=US'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    # O prefixo demo- identifica um projeto fictício usado somente nos testes.
    & firebase emulators:exec --only firestore --project demo-gadoapp-seguranca 'npm --prefix security-tests test'
    if ($LASTEXITCODE -ne 0) { throw 'Falha nos testes do Firestore.' }
}
finally {
    Pop-Location
    $env:JAVA_TOOL_OPTIONS = $previousJavaOptions
}