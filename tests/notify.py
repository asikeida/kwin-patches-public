# SPDX-License-Identifier: GPL-2.0-or-later
"""Exercise the GitHub issue lifecycle without sending any requests."""
import runpy

report = runpy.run_path("archlinux/notify.py")["report"]
calls = []
issues = [{"number": 1, "title": "[CI] Arch KWin 构建或发布失败", "user": {"login": "visitor"}}]


def request(path, method="GET", data=None):
    if method == "GET":
        return [[], issues]
    calls.append((path, method, data))
    if method == "POST" and path.endswith("/issues"):
        issues.append(dict(data, number=len(issues)+1, user={"login": "github-actions[bot]"}))


def run(check, build, sign="skipped", deploy="skipped"):
    calls.clear()
    report(dict(GITHUB_REPOSITORY="owner/example", GITHUB_RUN_ID="456",
                CHECK_RESULT=check, BUILD_RESULT=build, SIGN_RESULT=sign, DEPLOY_RESULT=deploy), request)


run("success", "failure")
assert len(calls) == 1 and calls[0][2]["assignees"] == ["owner"]
assert "https://github.com/owner/example/actions/runs/456" in calls[0][2]["body"]
run("success", "failure")
assert len(calls) == 1 and calls[0][0].endswith("/2/comments")
run("success", "skipped")
assert not calls
run("failure", "skipped")
assert len(calls) == 1 and calls[0][2]["title"].endswith("检查失败")
run("success", "skipped")
assert len(calls) == 2 and calls[-1][0].endswith("/3") and calls[-1][2]["state"] == "closed"
issues.pop()
run("success", "success")
assert len(calls) == 2 and calls[-1][0].endswith("/2") and calls[-1][1] == "PATCH"
issues.pop()
run("success", "skipped", "failure")
assert len(calls) == 1 and "仓库签名" in calls[0][2]["title"]
run("success", "skipped", "success", "failure")
assert calls[1][2]["state"] == "closed" and "Pages" in calls[2][2]["title"]
print("Notification checks passed")
