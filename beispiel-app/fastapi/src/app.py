from fastapi import FastAPI
from fastapi.responses import HTMLResponse
from pathlib import Path

app = FastAPI(
    title="Hello World Webserver",
    description="Ein einfacher Webserver mit FastAPI",
    version="1.0.0"
)

# Template-Verzeichnis
TEMPLATES_DIR = Path(__file__).parent / "templates"


def load_template(template_name: str) -> str:
    """Laedt ein HTML-Template aus dem templates-Verzeichnis"""
    template_path = TEMPLATES_DIR / template_name
    with open(template_path, "r", encoding="utf-8") as f:
        return f.read()


@app.get("/", response_class=HTMLResponse)
async def root():
    """Root-Endpunkt gibt 'hello world' zurueck"""
    return load_template("index.html")


@app.get("/test", response_class=HTMLResponse)
async def test():
    """Test-Endpunkt gibt 'das ist ein test' zurueck"""
    return load_template("test.html")


@app.get("/health")
async def health():
    """Health-Check Endpunkt fuer Monitoring"""
    return {"status": "healthy"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
