load("@rules_pkg//pkg:install.bzl", "pkg_install")
load("@rules_pkg//pkg:mappings.bzl", "pkg_files", "strip_prefix")
load("//build/kernel/kleaf:kernel.bzl", "ddk_module")

_supported_target_variants = [
    ("kalama-le", "defconfig"),
    ("kalama-le", "debug-defconfig"),
]

_module_enablement_map = {
    # "ALL" will enable for all target/variant combos
    "cnss2": ["ALL"],
    # Empty list disables the module build
    "icnss2": [],
    "cnss_nl": ["ALL"],
    "cnss_prealloc": ["ALL"],
    # List specific target/variants if needed
    "cnss_utils": ["ALL"],
    "wlan_firmware_service": ["ALL"],
    "cnss_plat_ipc_qmi_svc": ["ALL"],
}

def _get_module_list(target, variant):
    tv = "{}_{}".format(target, variant)

    ret = []
    for (mod, enabled_platforms) in _module_enablement_map.items():
        if "ALL" in enabled_platforms or tv in enabled_platforms:
            ret.append(mod)
            continue

    return [":{}_{}".format(tv, mod) for mod in ret]


def _module_defconfig(tv, module):
    return "build/{}_{}_defconfig".format(tv, module)


def _define_modules_for_target_variant(target, variant):
    tv = "{}_{}".format(target, variant)

    ddk_module(
        name = "{}_cnss2".format(tv),
        srcs = native.glob([
            "cnss2/main.c",
            "cnss2/bus.c",
            "cnss2/debug.c",
            "cnss2/pci.c",
            "cnss2/pci_platform.h",
            "cnss2/power.c",
            "cnss2/genl.c",
            "cnss2/*.h",
            "cnss_utils/*.h",
        ]),
        includes = ["cnss", "cnss_utils"],
        kconfig = "cnss2/Kconfig",
        defconfig = _module_defconfig(tv, "cnss2"),
        conditional_srcs =  {
            "CONFIG_CNSS2_QMI": {
                True: [
                    "cnss2/qmi.c",
                    "cnss2/coexistence_service_v01.c",
                    "cnss2/ip_multimedia_subsystem_private_service_v01.c",
                ]
            },
            "CONFIG_PCI_MSM": {
                True: [
                    "cnss2/pci_qcom.c",
                ],
            },
        },
        out = "cnss2.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            ":{}_cnss_utils".format(tv),
            ":{}_cnss_prealloc".format(tv),
            ":{}_wlan_firmware_service".format(tv),
            ":{}_cnss_plat_ipc_qmi_svc".format(tv),
            "//soc-repo:all_headers",
            ":wlan-platform-headers",
            "//soc-repo:{}/drivers/soc/qcom/qmi_helpers".format(tv),
            "//soc-repo:{}/drivers/iommu/qcom_iommu_util".format(tv),
            "//soc-repo:{}/kernel/trace/qcom_ipc_logging".format(tv),
            "//soc-repo:{}/drivers/soc/qcom/qcom_ramdump".format(tv),
            "//soc-repo:{}/drivers/soc/qcom/memory_dump_v2".format(tv),
            "//soc-repo:{}/drivers/bus/mhi/host/mhi".format(tv),
            "//soc-repo:{}/drivers/pinctrl/qcom/pinctrl-msm".format(tv),
            "//soc-repo:{}/drivers/soc/qcom/cmd-db".format(tv),
            "//soc-repo:{}/drivers/soc/qcom/qcom_aoss".format(tv),
            "//soc-repo:{}/drivers/pci/controller/pci-msm-drv".format(tv),
            "//soc-repo:{}/drivers/soc/qcom/minidump".format(tv),
        ],
    )

    ddk_module(
        name = "{}_icnss2".format(tv),
        srcs = native.glob([
            "icnss2/main.c",
            "icnss2/debug.c",
            "icnss2/power.c",
            "icnss2/genl.c",
            "icnss2/*.h",
            "cnss_utils/*.h",
        ]),
        includes = ["icnss2", "cnss_utils"],
        kconfig = "icnss2/Kconfig",
        defconfig = _module_defconfig(tv, "icnss2"),
        conditional_srcs = {
            "CONFIG_ICNSS2_QMI": {
                True: [
                    "icnss2/qmi.c",
                ],
            },
        },
        out = "icnss2.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            ":{}_cnss_utils".format(tv),
            ":{}_cnss_prealloc".format(tv),
            ":{}_wlan_firmware_service".format(tv),
            "//soc-repo:all_headers",
            ":wlan-platform-headers",
        ],
    )

    ddk_module(
        name = "{}_cnss_nl".format(tv),
        srcs = [
            "cnss_genl/cnss_nl.c",
        ],
        kconfig = "cnss_genl/Kconfig",
        defconfig = _module_defconfig(tv, "cnss_nl"),
        out = "cnss_nl.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            "//soc-repo:all_headers",
            ":wlan-platform-headers",
        ],
    )

    ddk_module(
        name = "{}_cnss_prealloc".format(tv),
        srcs = native.glob([
            "cnss_prealloc/cnss_prealloc.c",
            "cnss_utils/*.h",
        ]),
        includes = ["cnss_utils"],
        kconfig = "cnss_prealloc/Kconfig",
        defconfig = _module_defconfig(tv, "cnss_prealloc"),
        out = "cnss_prealloc.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            "//soc-repo:all_headers",
            ":wlan-platform-headers",
        ],
    )

    ddk_module(
        name = "{}_cnss_utils".format(tv),
        srcs = native.glob([
            "cnss_utils/cnss_utils.c",
            "cnss_utils/*.h"
        ]),
        kconfig = "cnss_utils/Kconfig",
        defconfig = _module_defconfig(tv, "cnss_utils"),
        out = "cnss_utils.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            "//soc-repo:all_headers",
            ":wlan-platform-headers",
        ],
    )

    ddk_module(
        name = "{}_wlan_firmware_service".format(tv),
        srcs = native.glob([
            "cnss_utils/wlan_firmware_service_v01.c",
            "cnss_utils/device_management_service_v01.c",
            "cnss_utils/*.h"
        ]),
        kconfig = "cnss_utils/Kconfig",
        defconfig = _module_defconfig(tv, "wlan_firmware_service"),
        out = "wlan_firmware_service.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            "//soc-repo:{}/drivers/soc/qcom/qmi_helpers".format(tv),
            "//soc-repo:all_headers",
        ],
    )

    ddk_module(
        name = "{}_cnss_plat_ipc_qmi_svc".format(tv),
        srcs = native.glob([
            "cnss_utils/cnss_plat_ipc_qmi.c",
            "cnss_utils/cnss_plat_ipc_service_v01.c",
            "cnss_utils/*.h"
        ]),
        kconfig = "cnss_utils/Kconfig",
        defconfig = _module_defconfig(tv, "cnss_plat_ipc_qmi_svc"),
        out = "cnss_plat_ipc_qmi_svc.ko",
        kernel_build = "//soc-repo:{}_base_kernel".format(tv),
        deps = [
            "//soc-repo:{}/drivers/soc/qcom/qmi_helpers".format(tv),
            "//soc-repo:{}/kernel/trace/qcom_ipc_logging".format(tv),
            "//soc-repo:all_headers",
        ],
    )

    pkg_files(
        name = "{}_dist_files".format(tv),
        srcs = _get_module_list(target, variant),
        strip_prefix = strip_prefix.files_only(),
        visibility = ["//visibility:private"],
    )
    pkg_install(
        name = "{}_modules_dist".format(tv),
        srcs = [":{}_dist_files".format(tv)],
        destdir = "out/target/product/{}/dlkm/lib/modules/".format(target),
    )

def define_modules():
    for (t, v) in _supported_target_variants:
        _define_modules_for_target_variant(t, v)
