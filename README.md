# open-abap-dbtablog

This repository provides the open-abap DDIC definition for `DBTABLOG` and a
minimal implementation of the SCU3 table change log reader APIs.

## Runtime requirement

`npm test` requires an `@abaplint/runtime` and `@abaplint/transpiler-cli`
release containing transpiler PR #2369, which adds the DBTABLOG write hook.
The currently installed 2.15.3 packages do not contain that hook, so the
change logging integration tests cannot pass until that release is published.
Update both dependencies when it is available.

The reader treats an update entry's `LOGDATA` as SAP's before-image and gets
the after-image from the next log entry or the current table row. The PR #2369
implementation currently writes the after-image for updates; this reader
expects that runtime behavior to be aligned with SAP before its update image
assertions pass.
