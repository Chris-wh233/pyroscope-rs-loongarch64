#!/bin/bash
set -eu

tag="${1:?usage: ci.sh <tag>}"

branch="${tag}-loongarch64"
upstream_url="https://github.com/grafana/pyroscope-rs.git"
default_branch="${GITHUB_REF_NAME:-main}"

git config user.name "wuhao"
git config user.email "wuhao01@loongson.cn"

patch_script="$(mktemp)"
cp ./scripts/patch_src.sh "$patch_script"
chmod +x "$patch_script"

if ! git remote get-url upstream >/dev/null 2>&1; then
  git remote add upstream "$upstream_url"
fi

git fetch upstream "refs/tags/${tag}:refs/tags/${tag}"

git checkout -B "$branch" "$tag"

# 补丁
"$patch_script" "$PWD"

if ! git diff --quiet || ! git diff --cached --quiet; then
  git add -A
  git commit -m "Apply LoongArch64 patches for ${tag}"
else
  echo "No patch changes detected."
fi

git push origin "$branch"

git fetch origin "$default_branch"
git checkout -B "$default_branch" "origin/$default_branch"

if ! grep -Fxq "$tag" existed.txt 2>/dev/null; then
  printf '%s\n' "$tag" >> existed.txt
  git add existed.txt
  git commit -m "Record processed version ${tag}"
  git push origin "$default_branch"
fi
