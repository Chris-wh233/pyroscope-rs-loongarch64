#!/bin/bash
set -eu

tag="${1:?usage: ci.sh <tag>}"

branch="${tag}-loongarch64"
upstream_url="https://github.com/grafana/pyroscope-rs.git"
default_branch="${GITHUB_REF_NAME:-main}"

git config user.name "wuhao"
git config user.email "wuhao01@loongson.cn"

echo "===================="
echo "Processing $tag..."

# 保存 patch_src.sh 到临时位置，防止 checkout 到上游 tag 时 scripts/ 目录消失
patch_script="$(mktemp)"
cp ./scripts/patch_src.sh "$patch_script"
chmod +x "$patch_script"

# 添加上游仓库 remote
if ! git remote get-url upstream >/dev/null 2>&1; then
  git remote add upstream "$upstream_url"
fi

# 拉取指定上游 tag 到本地，基于上游 tag 创建本地目标分支
git fetch upstream "refs/tags/${tag}:refs/tags/${tag}"
git checkout -B "$branch" "$tag"

# 补丁
echo "===================="
echo "patching..."
"$patch_script" "$PWD"
echo "patched"

# 提交变更并推送
if ! git diff --quiet || ! git diff --cached --quiet; then
  git add -A
  git commit -m "Apply LoongArch64 patches for ${tag}"
else
  echo "No patch changes detected."
fi

git push origin "$branch"

# 切回默认分支更新 existed.txt
git fetch origin "$default_branch"
git checkout -B "$default_branch" "origin/$default_branch"

if ! grep -Fxq "$tag" existed.txt 2>/dev/null; then
  printf '%s\n' "$tag" >> existed.txt
  git add existed.txt
  git commit -m "Record processed version ${tag}"
  git push origin "$default_branch"
fi

echo "===================="
echo "Done! New branch has been generated: ${branch}"
