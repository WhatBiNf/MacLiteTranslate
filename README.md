# Mac Lite Translate

一个 macOS 轻量翻译工具。把文本贴进去，用你自己的 API Key 翻译。程序不带任何密钥。

- `Enter` 翻译，`Shift+Enter` 换行，`Command+Return` 也可以翻译
- 中英文方向可以指定，也可以自动判断源语言
- 阿里百炼固定使用 `qwen-mt-plus`，请求里带 `translation_options`
- 其他服务用自定义接口，协议是 OpenAI Chat Completions（`/chat/completions`，Bearer Token）
- 历史记录保存在本机，可以删除单条，也可以清空
- API Key 只存在本机设置里，不会写进源码或安装包

自定义接口可以接大部分提供 OpenAI 兼容地址的服务，例如 DeepSeek、OpenAI、Kimi、智谱、硅基流动、OpenRouter、Groq、xAI、Gemini 的 OpenAI 兼容地址，以及本机的 Ollama。官方 Claude 和 Azure OpenAI 使用另一套协议，这一版不直接支持。官方 Claude 可以走 OpenRouter 这类兼容网关。

## 系统要求

macOS 14 或更高。用 Xcode 打开工程即可编译。

## 从源码运行

```bash
open MacLiteTranslate.xcodeproj
```

在 Xcode 里选择 `MacLiteTranslate` scheme，然后 Run。

## 下载安装包

GitHub Release 里的 `MacLiteTranslate-1.0.zip` 是未公证的 App。macOS 会拦截第一次打开，这是预期情况，不是文件损坏。

1. 解压 zip，把 `MacLiteTranslate.app` 拖进「应用程序」。
2. 双击打开。如果系统提示已损坏或无法验证开发者，打开「系统设置 → 隐私与安全性」，在安全性一栏点「仍要打开」。
3. 如果设置里没有这个按钮，在终端执行下面的命令后再打开：

```bash
xattr -dr com.apple.quarantine /Applications/MacLiteTranslate.app
```

这个安装包只用本机 ad-hoc 签名，没有 Apple 公证，也没有上架 Mac App Store。

## 设置接口

打开 App 后点右上角「设置」。

阿里百炼只填 DASHSCOPE API Key。模型固定是 `qwen-mt-plus`，地址是 `https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions`。

其他服务点「新增接口」，填写：

| 字段 | 说明 |
| --- | --- |
| Base URL | 服务的 API 根地址，程序会自动补上 `/chat/completions` |
| 模型名 | 该服务实际的模型 id |
| API Key | 这个接口自己的密钥 |
| Prompt | 可选。支持 `{{source}}`、`{{target}}`、`{{text}}`。留空则只返回译文 |

常用 Base URL：

- DeepSeek：`https://api.deepseek.com`
- OpenAI：`https://api.openai.com/v1`
- OpenRouter：`https://openrouter.ai/api/v1`
- 本机 Ollama：`http://127.0.0.1:11434/v1`

## 本地数据

App 开启了沙盒，数据在自己的容器里。安装包没有 Apple 开发者签名，钥匙串身份不稳定，所以密钥不放进钥匙串，避免每次打开都弹出授权。

- 普通设置和 API Key：容器中的 Preferences
- 历史记录：容器里的 `Application Support/MacLiteTranslate/history.json`。如果以后不以沙盒运行，而新位置还没有历史文件，会把容器里的这份历史复制过去

历史侧栏里，点一行可以把当时的原文和译文载入编辑区。行尾垃圾桶、右键「删除这条」，或选中后按 Delete，会删掉这一条。「清空」会先要求确认。

## 许可

MIT License。见 [LICENSE](LICENSE)。
