import argparse
import os

from dotenv import load_dotenv
from browser_use import Agent, Browser, ChatOpenAI


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run a Browser Use task with an OpenAI-compatible local model."
    )
    parser.add_argument("task", help="A plain-language browser task.")
    return parser.parse_args()


def main() -> None:
    load_dotenv()

    model = os.getenv("OLLAMA_MODEL", "qwen2.5:7b")
    base_url = os.getenv("OLLAMA_BASE_URL", "http://127.0.0.1:11434/v1")
    max_steps = max(1, min(int(os.getenv("MAX_STEPS", "8")), 12))

    llm = ChatOpenAI(
        model=model,
        base_url=base_url,
        api_key=os.getenv("OLLAMA_API_KEY", "ollama"),
    )

    browser = Browser("chromium")
    agent = Agent(
        task=parse_args().task,
        llm=llm,
        browser=browser,
    )

    try:
        result = agent.run_sync(max_steps=max_steps)
        print("\n--- Agent result ---")
        print(result.final_result())
    finally:
        browser.close()


if __name__ == "__main__":
    main()
