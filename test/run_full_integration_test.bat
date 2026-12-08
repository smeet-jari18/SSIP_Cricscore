@echo off
set "PATH=C:\oracleJdk-26\bin;%PATH%"
set "JAVA_HOME=C:\oracleJdk-26"
call firebase emulators:exec --only firestore "node test/test_full_integration_emulator.mjs"

