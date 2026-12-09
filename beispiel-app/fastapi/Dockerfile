# Multi-stage Build fuer optimale Image-Groesse
FROM python:3.11-slim as builder

# Arbeitsverzeichnis setzen
WORKDIR /app

# Python-Abhaengigkeiten kopieren
COPY requirements.txt .

# Abhaengigkeiten installieren
RUN pip install --no-cache-dir --user -r requirements.txt


# Finales Image
FROM python:3.11-slim

# Metadata
LABEL maintainer="your-email@example.com"
LABEL description="FastAPI Hello World Webserver"

# Nicht-Root-User fuer Sicherheit erstellen
RUN useradd -m -u 1000 appuser

# Arbeitsverzeichnis setzen
WORKDIR /app

# Python-Pakete vom Builder kopieren
COPY --from=builder /root/.local /home/appuser/.local

# Anwendungscode kopieren
COPY src/ ./src/

# User wechseln
USER appuser

# PATH aktualisieren fuer Python-Pakete
ENV PATH=/home/appuser/.local/bin:$PATH

# Port exponieren
EXPOSE 8000

# Healthcheck hinzufuegen
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')"

# Anwendung starten
CMD ["uvicorn", "src.app:app", "--host", "0.0.0.0", "--port", "8000"]
