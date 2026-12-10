from __future__ import annotations

import re

import oracledb
from harlequin.exception import HarlequinConnectionError, HarlequinQueryError

from adapter import OracleHarlequinAdapter as _UpstreamAdapter
from connection import OracleHarlequinConnection


class OracleHarlequinReadOnlyConnection(OracleHarlequinConnection):
    def __init__(self, conn_oracledb, init_message=""):
        super().__init__(conn_oracledb, init_message)
        self.conn.autocommit = False
        with self.conn.cursor() as cur:
            cur.execute("SET TRANSACTION READ ONLY")
        self._read_only = True

    def execute(self, query: str):
        match = re.match(
            r"^\s*(?:(?:--[^\n]*(?:\n|$))|(?:/\*.*?\*/\s*))*([A-Za-z]+)",
            query,
            re.DOTALL,
        )
        if match is None or match.group(1).upper() not in {"SELECT", "WITH"}:
            raise HarlequinQueryError(
                msg="This Oracle profile is read-only.",
                title="Write statement refused",
            )
        return super().execute(query)


class OracleHarlequinAdapter(_UpstreamAdapter):
    IMPLEMENTS_READ_ONLY = True

    def connect(self):
        try:
            options = {**self._options}
            username = options.get("username", "")
            password = options.get("password", "")
            tns = options.get("tns") or self._get_connection_target()[0]
            if tns is None:
                raise ValueError("no Oracle connection target")
            self._ensure_thick_mode(strict=True)
            if username and username != "os":
                conn = oracledb.connect(dsn=tns, user=username, password=password)
            else:
                conn = oracledb.connect(dsn=tns, externalauth=True)
            return OracleHarlequinReadOnlyConnection(
                conn, init_message=f"Connected to Oracle {tns} as {username}"
            )
        except Exception as e:
            raise HarlequinConnectionError(
                msg=str(e), title="Could not connect to Oracle"
            ) from e
