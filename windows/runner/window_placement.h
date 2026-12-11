#ifndef RUNNER_WINDOW_PLACEMENT_H_
#define RUNNER_WINDOW_PLACEMENT_H_

#include <windows.h>

#include "win32_window.h"

// FT-120 : place de la fenêtre principale.
//
// - Première ouverture : une zone client de |size| (unités logiques), comme
//   le contenu de 1280 × 720 de macOS ; la fenêtre est réduite à la zone de
//   travail du moniteur principal si elle est plus petite, et centrée dedans.
// - Ouvertures suivantes : la place et la taille « normales » retenues à la
//   dernière fermeture (registre de l'utilisateur), si elles tombent encore
//   sur un écran.

// |size| : zone client voulue (unités logiques). Elle devient la taille
// extérieure de la fenêtre (barre de titre et bords compris), réduite à la
// zone de travail du moniteur principal si besoin. Renvoie l'origine
// (unités logiques) qui centre la fenêtre dans cette zone.
Win32Window::Point CenteredOrigin(Win32Window::Size& size);

// Reprend la place retenue, sans montrer la fenêtre (elle l'est au premier
// rendu de Flutter). Ne fait rien si rien n'est retenu ou si la place ne
// tombe plus sur un écran.
void RestoreWindowPlacement(HWND window);

// Retient la place et la taille normales de |window| (à la fermeture).
void SaveWindowPlacement(HWND window);

#endif  // RUNNER_WINDOW_PLACEMENT_H_
