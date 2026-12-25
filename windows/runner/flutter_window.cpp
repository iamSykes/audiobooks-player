#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>
#include <string>

#include "flutter/generated_plugin_registrant.h"

namespace {

// Sent to this window when a media button was pressed.
constexpr UINT kMediaButtonMessage = WM_APP + 1;

using flutter::EncodableMap;
using flutter::EncodableValue;

template <typename T>
T Get(const EncodableMap& map, const char* key) {
  auto found = map.find(EncodableValue(key));
  if (found == map.end()) return T{};
  const T* value = std::get_if<T>(&found->second);
  return value ? *value : T{};
}

std::wstring GetText(const EncodableMap& map, const char* key) {
  auto text = Get<std::string>(map, key);
  if (text.empty()) return L"";
  int from = static_cast<int>(text.size());
  int size = MultiByteToWideChar(CP_UTF8, 0, text.data(), from, nullptr, 0);
  std::wstring wide(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), from, wide.data(), size);
  return wide;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetUpMediaControls();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::SetUpMediaControls() {
  media_controls_ =
      std::make_unique<MediaControls>(GetHandle(), kMediaButtonMessage);
  media_channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      flutter_controller_->engine()->messenger(), "audiobooks/media",
      &flutter::StandardMethodCodec::GetInstance());
  media_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "clear") {
      media_controls_->Clear();
      return result->Success();
    }
    const auto* map = std::get_if<EncodableMap>(call.arguments());
    if (call.method_name() != "update" || !map) {
      return result->NotImplemented();
    }
    MediaInfo info;
    info.title = GetText(*map, "title");
    info.author = GetText(*map, "author");
    info.chapter = GetText(*map, "chapter");
    info.cover = GetText(*map, "cover");
    info.playing = Get<bool>(*map, "playing");
    info.position = Get<double>(*map, "position");
    info.duration = Get<double>(*map, "duration");
    media_controls_->Update(info);
    result->Success();
  });

  // Compact floating mini-window / Always-on-Top support for Windows.
  window_channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      flutter_controller_->engine()->messenger(), "audiobooks/window",
      &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    HWND hwnd = GetHandle();
    if (!hwnd) return result->Success();
    const auto* map = std::get_if<EncodableMap>(call.arguments());
    if (call.method_name() == "setTopMost" && map) {
      bool top = Get<bool>(*map, "enabled");
      SetWindowPos(hwnd, top ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0, 0,
                   SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
      return result->Success();
    }
    if (call.method_name() == "setCompact" && map) {
      bool compact = Get<bool>(*map, "enabled");
      int w = compact ? 420 : 1200;
      int h = compact ? 168 : 780;
      SetWindowPos(hwnd, compact ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, w, h,
                   SWP_NOMOVE | SWP_NOACTIVATE);
      return result->Success();
    }
    result->NotImplemented();
  });
}

void FlutterWindow::OnDestroy() {
  window_channel_ = nullptr;
  media_channel_ = nullptr;
  media_controls_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case kMediaButtonMessage: {
      if (!media_channel_) return 0;
      switch (static_cast<MediaButton>(wparam)) {
        case MediaButton::kPlay:
          media_channel_->InvokeMethod("play", nullptr);
          break;
        case MediaButton::kPause:
          media_channel_->InvokeMethod("pause", nullptr);
          break;
        case MediaButton::kNext:
          media_channel_->InvokeMethod("next", nullptr);
          break;
        case MediaButton::kPrevious:
          media_channel_->InvokeMethod("previous", nullptr);
          break;
        case MediaButton::kSeek:
          media_channel_->InvokeMethod(
              "seek", std::make_unique<EncodableValue>(
                          static_cast<double>(lparam) / 1000));
          break;
      }
      return 0;
    }
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
