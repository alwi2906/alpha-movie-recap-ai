# Alpha Browser Agent

An isolated Browser Use workspace inside the existing repository. It does not modify the Flutter app or movie-recap server.

## What it does

- Accepts a plain-language browser task.
- Uses the open-source Browser Use Python library.
- Drives a local Chromium browser.
- Uses an Ollama model through Ollama's OpenAI-compatible API.
- Limits each run to 8 steps by default (maximum 12).

## Important cost note

The Browser Use Python library is MIT-licensed and can be used locally for free. Model inference needs compute. This project is configured for local Ollama, not Browser Use Cloud, so it does not require a Browser Use cloud key or paid browser credits.

A small GitHub Codespace may not have enough RAM/CPU to run a 7B model. Running Ollama on a separate machine also requires a reachable endpoint; `127.0.0.1` inside Codespaces means the Codespace itself, not your Android phone.

## Requirements

- Python 3.11+
- Ollama running on the same machine/environment as this app
- A model downloaded in Ollama, e.g. `qwen2.5:7b`
- Chromium installed by Browser Use

## Setup

```bash
cd browser-agent
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvx browser-use install
cp .env.example .env
```

In another terminal, start Ollama and download the model:

```bash
ollama serve
ollama pull qwen2.5:7b
```

Run a safe public-site test:

```bash
python main.py "Open https://example.com and report the page heading"
```

## Safety

- Test only on public websites that you are allowed to access.
- Do not provide passwords, payment details, recovery codes, or private information to the agent.
- Review actions before using the agent for forms, purchases, uploads, or account changes.
- Respect website terms and access controls. This project is not intended to bypass logins, Wi-Fi security, CAPTCHAs, or other protections.
- Do not commit your `.env` file or credentials.

## Current status

The starter code and automated syntax/dependency check are committed. Actual browser execution still needs to be run in a live Python environment with Ollama and Chromium available.
