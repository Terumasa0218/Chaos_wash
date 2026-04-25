import os
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from starlette.responses import Response
from starlette.staticfiles import StaticFiles
from starlette.types import Scope

from backend import database

WEB_BUILD_DIR = Path(os.getenv("WEB_BUILD_DIR", Path(__file__).parent.parent.parent.parent / "build" / "web"))


class CachedStaticFiles(StaticFiles):
    async def get_response(self, path: str, scope: Scope) -> Response:
        response = await super().get_response(path, scope)
        if response.status_code in (200, 304):
            response.headers["Cache-Control"] = "public, max-age=0, must-revalidate"
        return response


@asynccontextmanager
async def lifespan(app: FastAPI):
    database.init_db()
    yield


app = FastAPI(
    title="Backend",
    description="Backend API",
    version="0.1.0",
    lifespan=lifespan,
)


@app.get("/api/health")
def health_check():
    return {"status": "healthy"}

if WEB_BUILD_DIR.exists():
    app.mount("/", CachedStaticFiles(directory=WEB_BUILD_DIR, html=True), name="static")