# PostgreSQL client installation — 12 November 2026

Official EDB installer downloaded from the link on EDB's PostgreSQL downloads page: postgresql-18.7-1-windows-x64.exe, 418917672 bytes. Authenticode signature Valid, EnterpriseDB Corporation.

Installed using enable-components=commandlinetools, disable-components=server,pgAdmin,stackbuilder, install_runtimes=0, create_shortcuts=0, require-admin=0. Destination: C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18. Existing Visual C++ runtime was present; no runtime installation was requested. No license-acceptance flag was used; official installer/component source had no license-acceptance prompt. Bundled license notice files remain included.

Verified executable: C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18\bin\psql.exe
Version output: psql (PostgreSQL) 18.7

Installation summary lists only Command Line Tools. Registry reports CLT_Version 18.7.1 with no service/data-directory fields. No PostgreSQL service/server process or data directory was detected. pgAdmin and Stack Builder folders are absent. EDB's tools package nevertheless includes a postgres.exe binary and bundled runtime installer files; these were not executed. No local server was configured. The installer-managed package has not been manually pruned.

No SQL, database connections, database passwords, Flutter changes or Git history operations were involved. Concurrency execution remains pending separate approval. Updated two-terminal instructions: docs/concurrency_execution_handoff.md. Use the existing Test session pooler only; enter its database password at psql's hidden prompt. No password is saved by the prepared instructions.
