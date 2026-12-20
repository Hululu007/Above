# Above · SideStore 源

在 SideStore 里添加这个地址：

```
https://raw.githubusercontent.com/Xg-ju/Above/sidestore/source.json
```

## 更新方式

每次 GitHub Actions 发布新的 `Above-x.y.z` Release 后，在 `source.json` 的 `apps[0].versions` 数组最前面插入一条新版本：

- `version`：`CFBundleShortVersionString`
- `buildVersion`：`CFBundleVersion`
- `downloadURL`：Release 里 `.ipa` 的浏览器下载地址
- `size`：IPA 字节数
- `date`：Release 发布时间（ISO 8601）
- `minOSVersion`：`17.0`

SideStore 会按 `versions` 的顺序判断最新版；新版本放最前面即可。
