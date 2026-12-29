# Contributing

Report installation and cross-app issues here. For a bug in one tool, use its repository from the [app list](README.md). Include the suite version, CPU architecture, OS, Compose version and the smallest steps to reproduce. Use invented file names and hosts. Do not attach environment files, tokens, private logs or personal data.

For a version bump, change `versions.json` and the corresponding image references together. Use a full public commit for source builds and a multi-platform digest for upstream images. Test with an empty project on both native Linux runners. Keep service permissions opt-in and the default install local. Include a migration note for any persistent format change.
