import sys, plistlib
with open(sys.argv[1],"rb") as f:
    data = plistlib.load(f)
for key in ["UISupportedInterfaceOrientations","UISupportedInterfaceOrientations~ipad"]:
    print(key,data[key])
    assert set(data[key])=={"UIInterfaceOrientationLandscapeRight","UIInterfaceOrientationLandscapeLeft"}
assert data["CFBundleShortVersionString"]=="1.1" and data["CFBundleVersion"]=="4"
for key in ["CFBundleIcons", "CFBundleIcons~ipad"]:
    icon = data[key]["CFBundlePrimaryIcon"]
    print(key, icon)
    assert icon["CFBundleIconName"] == "Memory"
    assert icon["CFBundleIconFiles"]
