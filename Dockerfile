FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1

RUN apt-get update && \
    apt-get install -y python3 python3-pip libsndfile1 ffmpeg portaudio19-dev git && \
    rm -rf /var/lib/apt/lists/*

RUN useradd -r -u 1000 -m appuser

WORKDIR /app

RUN git clone --depth 1 https://github.com/Lex-au/Orpheus-FastAPI.git /app

RUN pip3 install --no-cache-dir torch torchaudio --index-url https://download.pytorch.org/whl/cpu && \
    pip3 install --no-cache-dir -r requirements.txt

RUN chown -R appuser:appuser /app

USER appuser

EXPOSE 5005

CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "5005", "--workers", "1"]
