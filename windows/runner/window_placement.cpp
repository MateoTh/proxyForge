#include "window_placement.h"

#include <flutter_windows.h>

#include <algorithm>

namespace {

constexpr const wchar_t kRegistryKey[] = L"Software\\proxyforge";
constexpr const wchar_t kRegistryValue[] = L"WindowPlacement";

// Part de la fenêtre qui doit rester sur un écran pour reprendre la place
// retenue (pixels physiques) : de quoi saisir la barre de titre.
constexpr LONG kMinVisibleWidth = 120;
constexpr LONG kMinVisibleHeight = 32;

using AdjustWindowRectExForDpiFn = BOOL __stdcall(LPRECT rect, DWORD style,
                                                  BOOL menu, DWORD ex_style,
                                                  UINT dpi);

// |size| : zone client voulue (unités logiques) ; devient la taille
// extérieure, barre de titre et bords compris, à 96 ppp (Win32Window::Create
// remet à l'échelle du moniteur). Sans l'API (avant Windows 10 1607), la
// taille reste celle de la zone client.
void AddWindowFrame(Win32Window::Size& size) {
  HMODULE user32 = ::GetModuleHandleW(L"user32.dll");
  if (!user32) {
    return;
  }
  auto adjust = reinterpret_cast<AdjustWindowRectExForDpiFn*>(
      ::GetProcAddress(user32, "AdjustWindowRectExForDpi"));
  if (adjust == nullptr) {
    return;
  }
  RECT rect = {0, 0, static_cast<LONG>(size.width),
               static_cast<LONG>(size.height)};
  if (!adjust(&rect, WS_OVERLAPPEDWINDOW, FALSE, 0, 96)) {
    return;
  }
  size.width = static_cast<unsigned int>(rect.right - rect.left);
  size.height = static_cast<unsigned int>(rect.bottom - rect.top);
}

// rcNormalPosition est en coordonnées d'espace de travail : elles partent du
// coin de la zone de travail du moniteur principal (barre des tâches en haut
// ou à gauche). Renvoie le décalage à ajouter pour passer en coordonnées
// écran.
POINT WorkspaceOffset() {
  const POINT zero = {0, 0};
  HMONITOR primary = ::MonitorFromPoint(zero, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO info = {};
  info.cbSize = static_cast<DWORD>(sizeof(info));
  if (!::GetMonitorInfoW(primary, &info)) {
    return zero;
  }
  const POINT offset = {info.rcWork.left - info.rcMonitor.left,
                        info.rcWork.top - info.rcMonitor.top};
  return offset;
}

// |rect| (coordonnées écran) est-il assez visible sur un écran ?
bool IsReachable(const RECT& rect) {
  HMONITOR monitor = ::MonitorFromRect(&rect, MONITOR_DEFAULTTONULL);
  if (!monitor) {
    return false;
  }
  MONITORINFO info = {};
  info.cbSize = static_cast<DWORD>(sizeof(info));
  if (!::GetMonitorInfoW(monitor, &info)) {
    return false;
  }
  RECT visible;
  if (!::IntersectRect(&visible, &rect, &info.rcWork)) {
    return false;
  }
  return visible.right - visible.left >= kMinVisibleWidth &&
         visible.bottom - visible.top >= kMinVisibleHeight;
}

}  // namespace

Win32Window::Point CenteredOrigin(Win32Window::Size& size) {
  AddWindowFrame(size);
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
  RECT rect = placement.rcNormalPosition;
  if (rect.right - rect.left <= 0 || rect.bottom - rect.top <= 0) {
    return;
  }
  const POINT offset = WorkspaceOffset();
  ::OffsetRect(&rect, offset.x, offset.y);
  if (!IsReachable(rect)) {
    return;
  }
  // La fenêtre reste cachée : Show() la montre à cette place, en taille
  // normale (une fenêtre agrandie n'est pas reprise agrandie).
  placement.flags = 0;
  placement.showCmd = SW_HIDE;
  // Deux passes : si la place retenue est sur un écran d'une autre échelle,
  // la première fait passer la fenêtre sur cet écran et peut déclencher
  // WM_DPICHANGED, que le runner traite en la redimensionnant ; la seconde
  // remet la taille retenue, sur le bon écran cette fois.
  ::SetWindowPlacement(window, &placement);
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
