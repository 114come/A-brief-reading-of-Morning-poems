import logging
from importlib import import_module

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1 import dynamic as dynamic_v1
from app.api.v1 import english as english_v1
from app.api.v1 import llm as llm_v1
from app.api.v1 import model as model_v1
from app.api.v1 import tenant as tenant_v1

logger = logging.getLogger(__name__)
from app.core.exceptions import (
    BusinessException,
    business_exception_handler,
    general_exception_handler,
    http_exception_handler,
)
from fastapi.exceptions import HTTPException

app = FastAPI(
    title="Low-code Platform API",
    version="0.1.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

# CORS（英语学习前端 dev 端口；如需更多来源在此追加）
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5174",
        "http://127.0.0.1:5174",
        "http://localhost:5173",
        "http://127.0.0.1:5173",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 注册异常处理器
app.add_exception_handler(BusinessException, business_exception_handler)  # type: ignore[arg-type]
app.add_exception_handler(HTTPException, http_exception_handler)  # type: ignore[arg-type]
app.add_exception_handler(Exception, general_exception_handler)

# 注册路由（核心：英语学习等轻量模块）
app.include_router(dynamic_v1.router, prefix="/api/v1")
app.include_router(english_v1.router, prefix="/api/v1")
app.include_router(tenant_v1.router, prefix="/api/v1")
app.include_router(model_v1.router, prefix="/api/v1")
app.include_router(llm_v1.router, prefix="/api/v1")

# 可选路由：依赖 numpy / qdrant / sentence-transformers 等重型包，
# 未安装时跳过而非整个后端起不来（英语学习功能不受影响）。
# 需要时：pip install -r requirements-ai.txt 后重启。
for _mod in ("agent", "knowledge_base", "workflow"):
    try:
        app.include_router(import_module(f"app.api.v1.{_mod}").router, prefix="/api/v1")
    except ModuleNotFoundError as exc:
        logger.warning("可选模块 %s 未启用（缺依赖 %s），英语学习功能不受影响", _mod, exc.name)


@app.on_event("startup")
def startup_event() -> None:
    from app.api.v1.dynamic import register_dynamic_routers
    from app.core.database import MasterSessionLocal, init_local_database
    from app.services.english.seed import seed_english_data, seed_english_tenant
    from app.services.tenant.seed import seed_permissions

    init_local_database()  # SQLite 本地模式自动建表；MySQL 模式为空操作
    db = MasterSessionLocal()
    try:
        seed_permissions(db)
        seed_english_tenant(db)
        seed_english_data(db)
    finally:
        db.close()

    register_dynamic_routers(app)


@app.get("/health")
def health_check() -> dict[str, str]:
    return {"status": "ok"}
