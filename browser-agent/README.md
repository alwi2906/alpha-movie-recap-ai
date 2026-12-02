# Alpha Browser Agent

An isolated Browser Use workspace inside the existing repository. It does not modify the Flutter app or movie-recap server.

## What it does

- Accepts a plain-language browser task.
- Uses the open-source Browser Use Python library.
- Drives local Chromium inside GitHub Codespaces.
- Uses a local Ollama model through Ollama's OpenAI-compatible API.
- Limits each run to 8 steps by default (maximum 12).

## Cost and hardware

The Browser Use Python library is MIT-licensed and can be used locally for free. Model inference needs compute. This project uses local Ollama and does not require Browser Use Cloud credits or a hosted browser account.

The default model is `qwen2.5:3b`, which is smaller than a 7B model but still needs memory and CPU. GitHub Codespaces has usage quotas; do not upgrade to a paid machine size just for this experiment.

## Codespaces setup

The repository includes a Dev Container configuration. Open the repository in Codespaces and let its post-create setup install Python dependencies and Chromium.

Then, in the Codespaces terminal, install and start Ollama:

```bash
curl -fsSL https://ollama.com/install.sh | sh
ollama serve > /tmp/ollama.log 2>&1 &
ollama pull qwen2.5:3b
```

In a second terminal, from the repository root:

```bash
cd browser-agent
cp .env.example .env
python main.py "Open https://example.com and report the page title"
```

If `.env` already exists, do not overwrite it; just run the task.

## Safety

- Test only on public websites that you are allowed to access.
- Do not provide passwords, payment details, recovery codes, or private information to the agent.
- Review actions before using the agent for forms, purchases, uploads, or account changes.
- Respect website terms and access controls. This project is not intended to bypass logins, Wi-Fi security, CAPTCHAs, or other protections.
- Do not commit your `.env` file or credentials.

## Current status

The starter code, Codespaces configuration, and CI syntax/dependency check are committed. Actual browser execution still needs a live Codespace with Ollama running.
