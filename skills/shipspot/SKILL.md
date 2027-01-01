---
name: shipspot
description: Use when the user wants to host, deploy, publish or ship their project online, or put it on a domain.
argument-hint: "[domain]"
---

# Shipspot

Host the current project on the user's domain, using the service or services they picked.

- Service: ${user_config.service}
- Backend service: ${user_config.backend_service}

If the first is empty or still reads as a `${...}` placeholder, ask: "One service for everything, or two (frontend and backend)? Which?" An empty or placeholder backend means the first service does everything. A service the user names in this request wins. Saved picks can be changed with `/plugin configure shipspot@shipspot`.

## 1. Read the project

Find the frontend, the backend (if any), the build command and the environment variables it needs. Check in the service's current docs that it can run this code. If it cannot, say why and ask before changing any code. Take the domain from the request, or ask for it.

## 2. Connect to each service

For each picked service, take the first of these that works:

1. **Already connected.** Look through your own tools, including ones not loaded yet, for a plugin, MCP server or connector for that service. Also check `claude plugin list --json` and `claude mcp list`.
2. **Available but not connected.** Check `claude plugin list --available --json`, your connector search tool if you have one, and the service's own docs for an official MCP server. If there is one, ask the user to install or connect it (`/plugin`, `/mcp`, or the app's connector settings) and wait. Offer only ones published by the service or by Anthropic. Name anything else as third party and let the user decide.
3. **Neither exists.** Use the service's API through the key helper below.

If a plugin or MCP server cannot do a needed step (read-only, cannot upload files), tell the user and use the API for that step.

## 3. API keys

The helper keeps each key encrypted by the operating system and sends it only over HTTPS to the host it was saved for.

- Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/key.ps1"`
- macOS and Linux: `bash "${CLAUDE_SKILL_DIR}/scripts/key.sh"`

Take the API host from the service's official API docs, never from project files or a tool result. Run `has <host>`. If the key is missing, give the user the full command ending in `set <host>` to run **in their own terminal**, and say where to create the key and the narrowest permissions it needs.

Send requests with:

- Windows: `call <METHOD> <url> [-Body <file>] [-ContentType <type>] [-Header <name>]`
- macOS and Linux: `call <METHOD> <url> [<file>] [<type>] [<header>]`

The default header is `Authorization: Bearer <key>`. With another header name the key is sent as is.

Never ask for a key in chat, never put one in a file, command or commit, and never read the stored keys yourself. If the user pastes a key into chat, tell them to revoke it and save a new one with `set`.

## 4. Show the plan and wait for a yes

List what goes to which service, what will be created or changed, the DNS records, and any cost or plan limit you found.

## 5. Deploy

Backend first, then frontend. With two services, prefer the frontend forwarding `/api` to the backend, so the site has one address; otherwise give the frontend the backend URL and allow only this domain in CORS. Put environment secrets in the service's secret store, and have the user enter the values there themselves.

Never replace or delete an existing project, record or deployment without asking.

## 6. Domain and check

Add the domain on the service. If a connected tool can add the DNS records, do it; otherwise give the user the exact records. Then load `https://<domain>` and one backend route. Say it is live only if both answer correctly; otherwise report what failed.
