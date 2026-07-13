#!/bin/bash

set -eu

src="${1}"

# 获取 framehop 版本
framehop_ver=$(awk '
  prev && /^version = "/ {
    sub(/^version = "/, "")
    sub(/"$/, "")
    print
    exit
  }
  /^name = "framehop"$/ { prev = 1; next }
  { prev = 0 }
' "${src}/Cargo.lock")

# 使用自己维护的 framehop 源码
sed -i 's#framehop =.*#framehop = { git = "https://github.com/Chris-wh233/framehop-loongarch64.git", branch = "'${framehop_ver}'-loongarch64", optional = true }#' "${src}/Cargo.toml"

# 将 loongarch64 加入白名单
awk '
  prev ~ /^[[:space:]]*target_os = "linux",[[:space:]]*$/ &&
  $0   ~ /^[[:space:]]*any\(target_arch = "x86_64", target_arch = "aarch64"\)[[:space:]]*$/ {
    indent = $0
    sub(/[^[:space:]].*$/, "", indent)
    $0 = indent "any(target_arch = \"x86_64\", target_arch = \"aarch64\", target_arch = \"loongarch64\")"
  }

  {
    print
    prev = $0
  }
' "${src}/src/backend/mod.rs" > "${src}/src/backend/mod.rs.new"

mv "${src}/src/backend/mod.rs.new" "${src}/src/backend/mod.rs"

# 新增 loongarch64 的 ucontext 寄存器提取
sed -i '/cfg(all(target_arch = "aarch64", target_os = "linux"))/i\
#[cfg(all(target_arch = "loongarch64", target_os = "linux"))]\
fn get_regs_from_context(ucontext: *mut c_void) -> Option<(UnwindRegsNative, u64)> {\
    let ucontext: *mut ucontext_t = ucontext as *mut ucontext_t;\
    if ucontext.is_null() {\
        return None;\
    }\
    let mcontext = unsafe { &(*ucontext).uc_mcontext };\
    Some((\
        UnwindRegsNative::new(\
            mcontext.__gregs[1] as u64,\
            mcontext.__gregs[3] as u64,\
            mcontext.__gregs[22] as u64,\
        ),\
        mcontext.__pc as u64,\
    ))\
}' "${src}/src/backend/pprofrs/backtrace/framehop_unwinder.rs"



