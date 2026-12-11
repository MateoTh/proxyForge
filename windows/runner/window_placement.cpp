#include "window_placement.h"

#include <flutter_windows.h>

#include <algorithm>

namespace {

constexpr const wchar_t kRegistryKey[] = L"Software\\proxyforge";
constexpr const wchar_t kRegistryValue[] = L"WindowPlacement";

}  // namespace

Win32Window::Point CenteredOrigin(Win32Window::Size& size) {
  RECT work;
  if (!::SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0)) {
    return Win32Window::Point(10, 10);
  }
  const POINT zero = {0, 0};
  HMONITOR primary = ::MonitorFromPoint(zero, MONITOR_DEFAULTTOPRIMARY);
  const double scale = FlutterDesktopGetDpiForMonitor(primary) / 96.0;

  // Zone de travail en unités logiques (Win32Window::Create remet à
  // l'échelle du moniteur).
  const double left = work.left / scale;
  const double top = work.top / scale;
  const double width = (work.right - work.left) / scale;
  const double height = (work.bottom - work.top) / scale;

  size.width = std::min(size.width, static_cast<unsigned int>(width));
  size.height = std::min(size.height, static_cast<unsigned int>(height));
  const double x = left + (width - size.width) / 2;
  const double y = top + (height - size.height) / 2;
  return Win32Window::Point(static_cast<unsigned int>(std::max(0.0, x)),
                            static_cast<unsigned int>(std::max(0.0, y)));
}

void RestoreWindowPlacement(HWND window) {
  if (!window) {
    return;
  }
  WINDOWPLACEMENT placement = {};
  DWORD bytes = static_cast<DWORD>(sizeof(placement));
  const LSTATUS status =
      ::RegGetValueW(HKEY_CURRENT_USER, kRegistryKey, kRegistryValue,
                     RRF_RT_REG_BINARY, nullptr, &placement, &bytes);
  if (status != ERROR_SUCCESS || bytes != sizeof(placement) ||
      placement.length != sizeof(placement)) {
    return;
  }
  const RECT& rect = placement.rcNormalPosition;
  if (rect.right - rect.left <= 0 || rect.bottom - rect.top <= 0 ||
      !::MonitorFromRect(&rect, MONITOR_DEFAULTTONULL)) {
    return;
  }
  // La fenêtre reste cachée : Show() la montre à cette place, en taille
  // normale (une fenêtre agrandie n'est pas reprise agrandie).
  placement.flags = 0;
  placement.showCmd = SW_HIDE;
  ::SetWindowPlacement(window, &placement);
}

void SaveWindowPlacement(HWND window) {
  if (!window) {
    return;
  }
  WINDOWPLACEMENT placement = {};
  placement.length = static_cast<UINT>(sizeof(placement));
  if (!::GetWindowPlacement(window, &placement)) {
    return;
  }
  HKEY key;
  if (::RegCreateKeyExW(HKEY_CURRENT_USER, kRegistryKey, 0, nullptr,
                        REG_OPTION_NON_VOLATILE, KEY_SET_VALUE, nullptr, &key,
                        nullptr) != ERROR_SUCCESS) {
    return;
  }
  ::RegSetValueExW(key, kRegistryValue, 0, REG_BINARY,
                   reinterpret_cast<const BYTE*>(&placement),
                   static_cast<DWORD>(sizeof(placement)));
  ::RegCloseKey(key);
}
