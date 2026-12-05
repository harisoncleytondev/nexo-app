#include "flutter_window.h"

#include <commdlg.h>
#include <shellapi.h>
#include <wincrypt.h>
#include <windows.h>

#include <fstream>
#include <optional>
#include <string>
#include <vector>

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

std::string WideToUtf8(const std::wstring& wstr) {
  if (wstr.empty()) return "";
  int len = WideCharToMultiByte(CP_UTF8, 0, wstr.c_str(), -1, nullptr, 0, nullptr, nullptr);
  if (len <= 0) return "";
  std::string out(len - 1, '\0');
  WideCharToMultiByte(CP_UTF8, 0, wstr.c_str(), -1, &out[0], len, nullptr, nullptr);
  return out;
}

std::optional<std::string> ShowSaveFileDialog(HWND hwnd,
                                              const std::string& file_name,
                                              const std::vector<uint8_t>& bytes) {
  wchar_t file_buf[MAX_PATH] = {};
  std::wstring wide_name = Utf8ToWide(file_name);
  wcsncpy_s(file_buf, wide_name.c_str(), _TRUNCATE);

  const wchar_t* filter = L"Todos os arquivos (*.*)\0*.*\0";
  const wchar_t* def_ext = nullptr;
  if (file_name.size() >= 4 && file_name.substr(file_name.size() - 4) == ".pdf") {
    filter = L"Documento PDF (*.pdf)\0*.pdf\0Todos os arquivos (*.*)\0*.*\0";
    def_ext = L"pdf";
  } else if (file_name.size() >= 5 && file_name.substr(file_name.size() - 5) == ".xlsx") {
    filter = L"Planilha Excel (*.xlsx)\0*.xlsx\0Todos os arquivos (*.*)\0*.*\0";
    def_ext = L"xlsx";
  } else if (file_name.size() >= 4 && file_name.substr(file_name.size() - 4) == ".csv") {
    filter = L"Arquivo CSV (*.csv)\0*.csv\0Todos os arquivos (*.*)\0*.*\0";
    def_ext = L"csv";
  }

  OPENFILENAMEW ofn = {};
  ofn.lStructSize = sizeof(OPENFILENAMEW);
  ofn.hwndOwner = hwnd;
  ofn.lpstrFilter = filter;
  ofn.lpstrFile = file_buf;
  ofn.nMaxFile = MAX_PATH;
  ofn.lpstrDefExt = def_ext;
  ofn.Flags = OFN_OVERWRITEPROMPT | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR;

  if (!GetSaveFileNameW(&ofn)) {
    return std::nullopt;
  }

  std::ofstream ofs(file_buf, std::ios::binary | std::ios::trunc);
  if (!ofs.is_open()) {
    return std::nullopt;
  }
  if (!bytes.empty()) {
    ofs.write(reinterpret_cast<const char*>(bytes.data()), static_cast<std::streamsize>(bytes.size()));
  }
  ofs.close();
  return WideToUtf8(file_buf);
}

std::wstring GetSessionFilePath() {
  wchar_t local_app_data[MAX_PATH] = {};
  DWORD len = GetEnvironmentVariableW(L"LOCALAPPDATA", local_app_data, MAX_PATH);
  std::wstring dir = (len > 0 && len < MAX_PATH) ? std::wstring(local_app_data) + L"\\Nexo" : L".";
  CreateDirectoryW(dir.c_str(), nullptr);
  return dir + L"\\session.dat";
}

bool SaveProtectedToken(const std::string& token) {
  std::wstring path = GetSessionFilePath();
  if (token.empty()) {
    DeleteFileW(path.c_str());
    return true;
  }

  DATA_BLOB in_blob = {};
  in_blob.pbData = reinterpret_cast<BYTE*>(const_cast<char*>(token.data()));
  in_blob.cbData = static_cast<DWORD>(token.size());
  DATA_BLOB out_blob = {};

  if (!CryptProtectData(&in_blob, L"NexoSession", nullptr, nullptr, nullptr,
                        CRYPTPROTECT_UI_FORBIDDEN, &out_blob)) {
    return false;
  }

  std::ofstream ofs(path, std::ios::binary | std::ios::trunc);
  bool ok = ofs.is_open();
  if (ok) {
    ofs.write(reinterpret_cast<const char*>(out_blob.pbData),
              static_cast<std::streamsize>(out_blob.cbData));
    ok = ofs.good();
    ofs.close();
  }
  LocalFree(out_blob.pbData);
  return ok;
}

std::optional<std::string> LoadProtectedToken() {
  std::wstring path = GetSessionFilePath();
  std::ifstream ifs(path, std::ios::binary | std::ios::ate);
  if (!ifs.is_open()) return std::nullopt;
  std::streamsize size = ifs.tellg();
  if (size <= 0) return std::nullopt;
  ifs.seekg(0, std::ios::beg);
  std::vector<BYTE> encrypted(static_cast<size_t>(size));
  if (!ifs.read(reinterpret_cast<char*>(encrypted.data()), size)) {
    return std::nullopt;
  }

  DATA_BLOB in_blob = {};
  in_blob.pbData = encrypted.data();
  in_blob.cbData = static_cast<DWORD>(encrypted.size());
  DATA_BLOB out_blob = {};

  if (!CryptUnprotectData(&in_blob, nullptr, nullptr, nullptr, nullptr,
                          CRYPTPROTECT_UI_FORBIDDEN, &out_blob)) {
    return std::nullopt;
  }

  std::string token(reinterpret_cast<const char*>(out_blob.pbData), out_blob.cbData);
  SecureZeroMemory(out_blob.pbData, out_blob.cbData);
  LocalFree(out_blob.pbData);
  return token;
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

  storage_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "nexo/storage",
          &flutter::StandardMethodCodec::GetInstance());

  storage_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "getToken") {
          auto token = LoadProtectedToken();
          if (token.has_value()) {
            result->Success(flutter::EncodableValue(*token));
          } else {
            result->Success(flutter::EncodableValue());
          }
        } else if (call.method_name() == "saveToken") {
          std::string token;
          if (const auto* args = std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto it = args->find(flutter::EncodableValue("token"));
            if (it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&it->second)) {
                token = *s;
              }
            }
          }
          result->Success(flutter::EncodableValue(SaveProtectedToken(token)));
        } else if (call.method_name() == "clearToken") {
          result->Success(flutter::EncodableValue(SaveProtectedToken("")));
        } else {
          result->NotImplemented();
        }
      });

  files_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "nexo/files",
          &flutter::StandardMethodCodec::GetInstance());

  files_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "saveFile") {
          std::string file_name = "nexo_export";
          std::vector<uint8_t> bytes;
          if (const auto* args = std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto n_it = args->find(flutter::EncodableValue("fileName"));
            if (n_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&n_it->second)) {
                file_name = *s;
              }
            }
            auto b_it = args->find(flutter::EncodableValue("bytes"));
            if (b_it != args->end()) {
              if (const auto* v = std::get_if<std::vector<uint8_t>>(&b_it->second)) {
                bytes = *v;
              }
            }
          }
          auto saved_path = ShowSaveFileDialog(GetHandle(), file_name, bytes);
          if (saved_path.has_value()) {
            result->Success(flutter::EncodableValue(*saved_path));
          } else {
            result->Success(flutter::EncodableValue());
          }
        } else {
          result->NotImplemented();
        }
      });

  storage_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "nexo/storage",
          &flutter::StandardMethodCodec::GetInstance());

  storage_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "getToken") {
          auto token = LoadProtectedToken();
          if (token.has_value()) {
            result->Success(flutter::EncodableValue(*token));
          } else {
            result->Success(flutter::EncodableValue());
          }
        } else if (call.method_name() == "saveToken") {
          std::string token;
          if (const auto* args = std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto it = args->find(flutter::EncodableValue("token"));
            if (it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&it->second)) {
                token = *s;
              }
            }
          }
          result->Success(flutter::EncodableValue(SaveProtectedToken(token)));
        } else if (call.method_name() == "clearToken") {
          result->Success(flutter::EncodableValue(SaveProtectedToken("")));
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
  files_channel_.reset();
  storage_channel_.reset();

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
