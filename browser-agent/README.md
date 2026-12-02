# Alpha Browser Agent

A separate starter workspace for experimenting with Browser Use. It does not modify the Flutter app or the existing movie-recap server.

## Design

- Python browser automation using the open-source Browser Use library.
- Local Ollama model by default (no hosted browser account or API key in this starter).
- Headless Chromium for container environments such as GitHub Codespaces.
- A short step limit to reduce accidental actions.

> The Python library is open-source, but local model inference still needs compute. Running Ollama inside a small Codespace may be too resource-intensive. This starter is scaffolded first; test runtime and model availability before relying on it.

## Requirements

- Python 3.11+
- Ollama running and reachable from the Python environment
- A model installed in Ollama, for example `qwen2.5:7b`

## Setup in a Linux environment

```bash
cd browser-agent
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
playwright install chromium
cp .env.example .env
```

Make sure Ollama is running and the selected model has been downloaded:

```bash
ollama pull qwen2.5:7b
```

Then run:

```bash
python main.py "Open https://example.com and tell me the page title"
```

## Safety

- Start with public, non-sensitive websites.
- Do not enter passwords, payment details, recovery codes, or private data.
- Review the task before running it; the agent may click or submit forms.
- Respect site terms and access controls. This tool is not for bypassing logins, Wi-Fi security, CAPTCHAs, or other protections.
- Keep credentials out of Git. The `.env` file is ignored.

## Next step

Confirm the runtime in Codespaces and choose a model that the available CPU/RAM can support. Only then connect a real Google AI Studio session, using a user-controlled login flow.
