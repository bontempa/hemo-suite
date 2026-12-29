# Security

Use [private reporting](https://github.com/bontempa/hemo-suite/security/advisories/new) for sensitive reports. Include the affected version, platform and a minimal example using test data only. Never put credentials, keys, host details or real files in a public issue.

The examples target one trusted operator on a local machine. Loopback is not authentication: other local users and processes may reach the ports. Keep the services off public networks. Treat access to a Docker socket as host administration, even with a read-only socket mount. Mount only folders you intend to share. Do not reuse a sign-in token across applications.
