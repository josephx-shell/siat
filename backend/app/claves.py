"""Contraseñas con PBKDF2 (biblioteca estándar de Python, sin dependencias).

Nunca se guarda la contraseña en texto plano: solo sal + hash.
"""
import hashlib
import hmac
import os

ITERACIONES = 200_000


def generar_hash(clave: str) -> str:
    sal = os.urandom(16)
    h = hashlib.pbkdf2_hmac("sha256", clave.encode(), sal, ITERACIONES)
    return f"{sal.hex()}${h.hex()}"


def verificar(clave: str, guardado: str) -> bool:
    try:
        sal_hex, h_hex = guardado.split("$")
    except (ValueError, AttributeError):
        return False
    h = hashlib.pbkdf2_hmac("sha256", clave.encode(), bytes.fromhex(sal_hex), ITERACIONES)
    return hmac.compare_digest(h.hex(), h_hex)
