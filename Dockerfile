# Stage 1 : Installation des dépendances
FROM python:3.12 AS build

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# Stage 2 : Exécution de l'application
FROM python:3.12-slim

WORKDIR /app

COPY --from=build /install /usr/local
COPY app/ app/
COPY models/ models/

RUN useradd --uid 10001 --no-create-home app
RUN chown -R app:app /app
USER 10001

EXPOSE 8000


CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]