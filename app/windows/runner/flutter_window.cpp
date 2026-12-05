#include "flutter_window.h"

#include <shellapi.h>
#include <windows.h>

#include <optional>
#include <string>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"

namespace {

std::wstring Utf8ToWide(const std::string& str) {
  if (str.empty()) return L"";
  int len = MultiByteToWideChar(CP_UTF8, 0, str.c_str(), -1, nullptr, 0);
  if (len <= 0) return L"";
  std::wstring out(len - 1, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, str.c_str(), -1, &out[0], len);
  return out;
}

void ShowNativeWindowsNotification(HWND hwnd, bool* tray_added,
                                   const std::string& title,
                                   const std::string& body) {
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = hwnd;
  nid.uID = 1001;
  nid.uFlags = NIF_ICON | NIF_TIP | NIF_INFO;
  nid.hIcon = LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
  wcsncpy_s(nid.szTip, L"Nexo", _TRUNCATE);
  wcsncpy_s(nid.szInfoTitle, Utf8ToWide(title).c_str(), _TRUNCATE);
  wcsncpy_s(nid.szInfo, Utf8ToWide(body).c_str(), _TRUNCATE);
  nid.dwInfoFlags = NIIF_USER | NIIF_LARGE_ICON;
  nid.hBalloonIcon = nid.hIcon;

  if (!*tray_added) {
    Shell_NotifyIconW(NIM_ADD, &nid);
    *tray_added = true;
  } else {
    Shell_NotifyIconW(NIM_MODIFY, &nid);
  }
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

  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());

  notification_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "nexo/notifications",
          &flutter::StandardMethodCodec::GetInstance());

  notification_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "showNow") {
          std::string title = "Nexo";
          std::string body;
          if (const auto* args = std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto t_it = args->find(flutter::EncodableValue("title"));
            if (t_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&t_it->second)) {
                title = *s;
              }
            }
            auto b_it = args->find(flutter::EncodableValue("body"));
            if (b_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&b_it->second)) {
                body = *s;
              }
            }
          }
          ShowNativeWindowsNotification(GetHandle(), &tray_icon_added_, title, body);
          result->Success(flutter::EncodableValue(true));
        } else {
          result->NotImplemented();
        }
      });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (tray_icon_added_) {
    NOTIFYICONDATAW nid = {};
    nid.cbSize = sizeof(NOTIFYICONDATAW);
    nid.hWnd = GetHandle();
    nid.uID = 1001;
    Shell_NotifyIconW(NIM_DELETE, &nid);
    tray_icon_added_ = false;
  }
  notification_channel_.reset();

  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
