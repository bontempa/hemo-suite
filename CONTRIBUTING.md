# Contributing

Report installation and cross-app issues here. For a bug in one tool, use its repository from the [app list](README.md). Include the suite version, CPU architecture, OS, Compose version and the smallest steps to reproduce. Use invented file names and hosts. Do not attach environment files, tokens, private logs or personal data.

For a version bump, change `versions.json` and the corresponding image references together. Use the version and multi-platform digest published by the app. Run `bash scripts/check-images.sh` to check the profile mappings and pins. Do not add app build steps here. Test with an empty project on both native Linux runners. Keep service permissions opt-in and the default install local. Include a migration note for any persistent format change.
