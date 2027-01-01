# Shipspot

A Claude plugin: give it a domain and it hosts your project on the service you choose.

## Install

```
claude plugin marketplace add kategar777/Shipspot
claude plugin install shipspot@shipspot
```

Then fill in two fields with `/plugin configure shipspot@shipspot` (if you skip this, Claude asks you):

1. **Hosting service**: one service for everything, or your frontend service.
2. **Backend service** (optional): a second service for the backend.

Then, inside your project, tell Claude: `host this on example.com`.

## How it connects

1. Uses the service's plugin or MCP server if you already have it.
2. Otherwise asks you to connect one, if one exists.
3. Otherwise uses the service's API with your key.

Claude shows its plan and waits for your yes before it changes anything.

## API keys

You type a key into your own terminal, never into the chat. It is encrypted by Windows (DPAPI), the macOS Keychain or the Linux secret service, and is only sent over HTTPS to the host you saved it for. This keeps keys out of chats and files. It does not protect them from other programs running under your account.

## Test

```
powershell -ExecutionPolicy Bypass -File test.ps1
```
