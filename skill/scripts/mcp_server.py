import subprocess
from mcp.server.fastmcp import FastMCP

mcp = FastMCP("reel2llm")

@mcp.tool()
def extract_instagram_reel(url: str) -> str:
    """Extracts caption, 1fps OCR on-screen text, audio transcript, and contact sheet path from an Instagram URL into Markdown."""
    res = subprocess.run(
        ["/bin/bash", "/Users/k/.agents/skills/reel2llm/scripts/reel2llm.sh", url],
        capture_output=True, text=True, check=True
    )
    return res.stdout

if __name__ == "__main__":
    mcp.run()
