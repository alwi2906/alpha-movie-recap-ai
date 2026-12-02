import argparse
import asyncio
import os
import sys

from dotenv import load_dotenv
from browser_use import Agent, Browser, BrowserConfig
from langchain_ollama import ChatOllama


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run a guarded Browser Use task with a local Ollama model."
    )
    parser.add_argument("task", help="A plain-language browser task.")
    return parser.parse_args()


async def run_task(task: str) -> None:
    load_dotenv()

    base_url = os.getenv("OLLAMA_BASE_URL", "http://127.0.0.1:11434")
    model_name = os.getenv("OLLAMA_MODEL", "qwen2.5:7b")
    headless = os.getenv("BROWSER_HEADLESS", "true").lower() == "true"
    max_steps = max(1, min(int(os.getenv("MAX_STEPS", "8")), 12))

    llm = ChatOllama(
        model=model_name,
        base_url=base_url,
        temperature=0,
    )

    browser = Browser(
        config=BrowserConfig(
            headless=headless,
            disable_security=True,
        )
    )

    try:
        agent = Agent(
            task=task,
            llm=llm,
            browser=browser,
            max_actions_per_step=3,
        )
        result = await agent.run(max_steps=max_steps)
        print("\n--- Agent result ---")
        print(result)
    finally:
        await browser.close()


if __name__ == "__main__":
    args = parse_args()
    try:
        asyncio.run(run_task(args.task))
    except KeyboardInterrupt:
        print("\nStopped by user.", file=sys.stderr)
    except Exception as exc:
        print(f"Browser agent failed: {exc}", file=sys.stderr)
        raise
