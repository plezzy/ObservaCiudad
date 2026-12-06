"""Autenticación Basic solo para demostración local, nunca producción."""
from dataclasses import dataclass
import hmac
import os
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBasic, HTTPBasicCredentials

basic = HTTPBasic()

@dataclass(frozen=True)
class Principal:
    usuario_id: int
    perfil: str

ACCOUNTS = (
    ("CIUDADANO", "DEMO_CITIZEN"),
    ("MODERADOR", "DEMO_MODERATOR"),
    ("ADMINISTRADOR", "DEMO_ADMIN"),
)

def get_principal(credentials: HTTPBasicCredentials = Depends(basic)) -> Principal:
    # No se aceptan contraseñas predeterminadas: se requiere configuración explícita.
    for perfil, prefix in ACCOUNTS:
        name = os.getenv(prefix + "_USERNAME", "")
        password = os.getenv(prefix + "_PASSWORD", "")
        id_raw = os.getenv(prefix + "_ID", "")
        if not (name and password and id_raw):
            continue
        if (hmac.compare_digest(credentials.username.encode(), name.encode())
                and hmac.compare_digest(credentials.password.encode(), password.encode())):
            try:
                return Principal(usuario_id=int(id_raw), perfil=perfil)
            except ValueError:
                break
    raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED,
                        detail="Credenciales inválidas", headers={"WWW-Authenticate": "Basic"})

def only(*roles):
    def require(p: Principal = Depends(get_principal)):
        if p.perfil not in roles:
            raise HTTPException(status_code=403, detail="Sin permiso para esta operación")
        return p
    return require
