# Santa Akter Multi-Agent — Render Starter

This is a deployable **backend foundation**, not a finished multi-agent WhatsApp product.
It includes admin-secret protected agent provisioning (maximum 10), a per-agent 24-hour
QR-link workflow for individual WhatsApp sessions, Supabase tables for accounts,
conversations, messages, assignments and audit logs, and Render Blueprint configuration.

## Important integration boundary

- Individual QR pairing uses Baileys, an unofficial WhatsApp Web client library. It is not
  the official WhatsApp Business Platform and may break or be restricted by WhatsApp.
  Use only accounts you own or are authorized to manage.
- Shared/team inbox is represented in the database foundation only. To operate a shared
  business number, finish Meta WhatsApp Cloud API onboarding, webhook verification,
  inbound/outbound message handlers, template handling, and agent login/authorization.
  Those production features are not implemented in this starter.
- QR share pages last 24 hours; the WhatsApp pairing QR itself can rotate or expire sooner.
- Do not treat an admin secret as an agent login. Add a proper authentication provider
  (e.g. Supabase Auth) before exposing agent-facing APIs publicly.

## 1. Supabase

1. Create a Supabase project.
2. Run `supabase.sql` in SQL Editor.
3. Copy Project URL and the `service_role` key from Project Settings → API.
4. Keep the service-role key only in Render environment variables.

## 2. GitHub

Upload the contents of this folder to the repository root. Never commit `.env`,
`auth_sessions/`, WhatsApp credentials, or secrets.

## 3. Render

Create a Web Service from the GitHub repository, or use `render.yaml` as a Blueprint.
- Runtime: Node
- Build: `npm install`
- Start: `npm start`
- Health check: `/health`
- Persistent disk: `/var/data` (required for Baileys credentials)

Set `BASE_URL`, `ADMIN_SECRET_KEY` (random, 32+ chars), `SUPABASE_URL`, and
`SUPABASE_SERVICE_ROLE_KEY` in Render. Render provides `PORT` automatically.

## 4. Create agents

```bash
curl -X POST "$BASE_URL/api/admin/agents" \
  -H "Content-Type: application/json" \
  -H "x-admin-secret: $ADMIN_SECRET_KEY" \
  -d '{"displayName":"Agent One","email":"agent1@example.com"}'
```
List agents:

```bash
curl "$BASE_URL/api/admin/agents" -H "x-admin-secret: $ADMIN_SECRET_KEY"
```

The server rejects creation after 10 agents.

## 5. Create an individual QR session for an agent

Use the `id` returned when creating the agent:

```bash
curl -X POST "$BASE_URL/api/create-24h-qr" \
  -H "Content-Type: application/json" \
  -H "x-admin-secret: $ADMIN_SECRET_KEY" \
  -d '{"userName":"Agent One","agentId":"AGENT_UUID","accountType":"individual"}'
```
The response includes `liveQrPageUrl` and `expiresAt`. Keep the URL private; anyone who
obtains it may be able to view the current pairing QR while the session is pending.

## 6. API overview

- `GET /health`
- `GET /api/admin/agents` — admin secret required
- `POST /api/admin/agents` — admin secret required; maximum 10
- `PATCH /api/admin/agents/:id/status` — admin secret required
- `POST /api/create-24h-qr` — admin secret required; optional active `agentId`
- `GET /api/qr-status/:token`
- `GET /qr/:token`

## Production checklist before public use

- Add Supabase Auth and per-agent authorization/RLS policies.
- Implement Meta Cloud API shared inbox webhooks and send-message endpoint.
- Add conversation assignment UI and audit logging in API handlers.
- Add single-instance/locking safeguards and scheduled cleanup for expired sessions.
- Review provider terms, privacy, data retention, and security with a qualified engineer.
