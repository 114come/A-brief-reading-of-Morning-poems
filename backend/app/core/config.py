from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

# backend/ 目录（.env 固定放这里，与启动时的工作目录无关）
BACKEND_DIR = Path(__file__).resolve().parents[2]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=str(BACKEND_DIR / ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # 本地模式：设置后优先于下方 MySQL 配置，如
    # DATABASE_URL=sqlite:///data/chaoci.db（相对路径以 backend/ 为基准）
    DATABASE_URL: str = ""

    # Master DB
    MASTER_DB_HOST: str = "localhost"
    MASTER_DB_PORT: int = 3306
    MASTER_DB_USER: str = "root"
    MASTER_DB_PASSWORD: str = ""
    MASTER_DB_NAME: str = "lowcode_master"

    # Redis
    REDIS_HOST: str = "localhost"
    REDIS_PORT: int = 6379
    REDIS_DB: int = 0

    # JWT
    SECRET_KEY: str = "change-me-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7

    # App
    APP_ENV: str = "development"
    APP_PORT: int = 8000

    # Encryption (for API keys etc.)
    ENCRYPTION_KEY: str = "change-me-in-production-32bytes!"

    # Qdrant
    QDRANT_STORAGE_PATH: str = "data/qdrant_storage"

    # Embedding
    EMBEDDING_MODEL_NAME: str = "data/bge-model"
    EMBEDDING_BATCH_SIZE: int = 32

    # Chunking
    CHUNK_SIZE: int = 512
    CHUNK_OVERLAP: int = 128

    # Upload
    UPLOAD_STORAGE_PATH: str = "storage/uploads"

    # Agent
    AGENT_MAX_ITERATIONS: int = 10
    AGENT_SESSION_TTL: int = 86400  # Redis 会话 TTL（24小时）

    # LLM（用于例句翻译等；在 .env 配置后启动时自动注册为 provider）
    LLM_API_KEY: str = ""
    LLM_BASE_URL: str = ""  # 如 https://api.deepseek.com/v1 或 https://dashscope.aliyuncs.com/compatible-mode/v1
    LLM_MODEL: str = ""  # 如 deepseek-chat / qwen-plus / ernie-4.0-8k
    LLM_PROVIDER_TYPE: str = "custom"  # openai/custom/wenxin/qianwen

    @property
    def MASTER_DATABASE_URL(self) -> str:
        if self.DATABASE_URL:
            url = self.DATABASE_URL
            # sqlite 相对路径统一锚定到 backend/，避免随启动目录漂移
            prefix = "sqlite:///"
            if url.startswith(prefix) and not url.startswith("sqlite:////"):
                rel = url[len(prefix):]
                if rel and rel != ":memory:" and not Path(rel).is_absolute():
                    return prefix + str(BACKEND_DIR / rel)
            return url
        return (
            f"mysql+pymysql://{self.MASTER_DB_USER}:{self.MASTER_DB_PASSWORD}"
            f"@{self.MASTER_DB_HOST}:{self.MASTER_DB_PORT}/{self.MASTER_DB_NAME}"
        )

    @property
    def IS_SQLITE(self) -> bool:
        return self.MASTER_DATABASE_URL.startswith("sqlite")

    @property
    def REDIS_URL(self) -> str:
        return f"redis://{self.REDIS_HOST}:{self.REDIS_PORT}/{self.REDIS_DB}"


@lru_cache
def get_settings() -> Settings:
    return Settings()


def _reset_settings_for_test() -> None:
    get_settings.cache_clear()


settings = get_settings()
