# Weekly operator password

The operator signs in as `P5_WORKFLOW_ADMIN`. The system generates a random password and replaces it every seven days. Existing operator sessions become invalid after rotation. If the service was offline, it rotates at the next start or access.

## Owner instructions

1. Open a private terminal on the server using the authorized owner account.
2. In `innovation/citizen-web`, run `npm run owner:password -- show`.
3. Give the current password to the controller privately using an approved password manager or secure channel. The controller can save it in their password manager.
4. At the next rotation, run the same command to retrieve the new current password. The command shows the next rotation time in UTC. Future passwords do not exist in advance.

Use `npm run owner:password -- rotate` in a private interactive terminal to replace a compromised password immediately. It signs out existing sessions. Never paste output into chat, screenshots, logs or Git.

## Setup and deployment

Run `npm run owner:password -- init` once as the authorized service owner before starting the operator server. The vault is stored outside the repository in the account's home directory by default. Set `ABANY_OPERATOR_VAULT_DIR` to an absolute private persistent directory when deploying. The service and owner commands must use the same directory and key. Initialization refuses to overwrite an existing vault.

The local vault encrypts credentials with AES-256-GCM. By default its key is stored in the same OS-restricted directory. Restrict access to the service and authorized owner; anyone who can read both files can recover the password. For hosted deployment, inject a 32-byte base64 `ABANY_OPERATOR_VAULT_KEY` from a managed secret store, protect the directory, back up the vault and key separately, and use a single persistent service instance. The owner needs authorized access to the same key and directory. Never commit keys or vault files. Database and session secrets remain separate from this operator password.

NIST advises against routine forced changes to human passwords absent evidence of compromise. Weekly rotation is enabled here at the project owner's request. For a production deployment, consider individual accounts and multifactor authentication with the organization's identity provider.
