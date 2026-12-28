# SPDX-License-Identifier: GPL-2.0-or-later
"""Keep one owner-assigned incident per workflow failure type."""
import json
import os
import subprocess


def api(path, method="GET", data=None):
    cmd = ["gh", "api", path, "--method", method]
    if data is None:
        cmd.extend(["--paginate", "--slurp"])
    else:
        cmd.extend(["--input", "-"])
    result = subprocess.run(cmd, check=True, text=True,
                            stdout=subprocess.PIPE, input=json.dumps(data) if data else None)
    return json.loads(result.stdout)


def report(env, request=api):
    repo = env["GITHUB_REPOSITORY"]
    owner = repo.split("/")[0]
    url = f"https://github.com/{repo}/actions/runs/{env['GITHUB_RUN_ID']}"
    endpoint = f"repos/{repo}/issues"
    check, build = env["CHECK_RESULT"], env["BUILD_RESULT"]
    pages = request(f"{endpoint}?state=open&creator=github-actions%5Bbot%5D&per_page=100")
    incidents = {issue["title"]: issue["number"] for page in pages for issue in page
                 if "pull_request" not in issue and issue["user"]["login"] == "github-actions[bot]"}
    stages = [("检查", check), ("构建或发布", build),
              ("仓库签名", env.get("SIGN_RESULT")), ("Pages 部署", env.get("DEPLOY_RESULT"))]
    for label, status in stages:
        if status not in ("success", "failure"):
            continue
        title = f"[CI] Arch KWin {label}失败"
        number = incidents.get(title)
        if status == "failure":
            base = env.get("BASE") or "未取得版本"
            body = f"Arch KWin {label}失败（{base}）。[查看运行日志]({url})"
            if number:
                request(f"{endpoint}/{number}/comments", "POST", {"body": body})
            else:
                request(endpoint, "POST", {"title": title, "body": body, "assignees": [owner]})
        elif number:
            request(f"{endpoint}/{number}/comments", "POST",
                    {"body": f"[后续{label}已通过]({url})，自动关闭。"})
            request(f"{endpoint}/{number}", "PATCH", {"state": "closed"})


if __name__ == "__main__":
    report(os.environ)
