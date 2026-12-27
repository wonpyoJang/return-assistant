"""시스템 관리자가 계정을 만들고 역할을 정한다."""

import staff


class handler(staff.StaffHandler):
    def do_GET(self):
        self.safely(self._list)

    def _list(self) -> None:
        if not self.need("accounts"):
            return
        _, state = staff.load(fresh=True)
        accounts = [
            {
                "username": username,
                "name": account["name"],
                "role": account["role"],
                "suspended": account["suspended"],
                "temporary": account["temporary"],
            }
            for username, account in sorted(state["accounts"].items())
        ]
        roles = {key: label for key, (label, _) in staff.ROLES.items()}
        value = {
            "accounts": accounts,
            "roles": roles,
            "rights": {key: can for key, (_, can) in staff.ROLES.items()},
            "log": state["log"][:30],
        }
        self.reply(200, value)

    def do_POST(self):
        body = self.json_body()
        if body is not None:
            self.safely(lambda: self._change(body))

    def _change(self, body: dict) -> None:
        if not self.need("accounts"):
            return
        username, role = body.get("username"), body.get("role")
        if body.get("action") == "create":
            password = staff.create(
                self.username, username, body.get("name"), role
            )
        else:
            password = staff.manage(
                self.username, username, body.get("action"), role
            )
        self.reply(200, {"ok": True, "password": password})
