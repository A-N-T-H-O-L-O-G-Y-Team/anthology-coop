#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <filesystem>
#include <string>
#include <vector>

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR, int)
{
    wchar_t image[32768];
    const DWORD length = GetModuleFileNameW(nullptr, image, ARRAYSIZE(image));
    if (!length || length == ARRAYSIZE(image)) return ERROR_BAD_PATHNAME;
    const auto bin = std::filesystem::path(image).parent_path();
    const auto game = bin.parent_path().parent_path();
    const auto engine = bin / L"AnthologyXRazom.exe";
    const DWORD size = GetEnvironmentVariableW(L"PATH", nullptr, 0);
    std::vector<wchar_t> previous(size ? size : 1);
    if (size && GetEnvironmentVariableW(L"PATH", previous.data(), size) >= size)
        return ERROR_INSUFFICIENT_BUFFER;
    const auto path = (game / L"bin").wstring() + L";" + previous.data();
    if (!SetEnvironmentVariableW(L"PATH", path.c_str())) return GetLastError();
    std::wstring command = L"\"" + engine.wstring() + L"\" -fsltx fsgame_xrrazom.ltx -ltx user.ltx -smap1536 -nointro";
    STARTUPINFOW startup{};
    startup.cb = sizeof(startup);
    PROCESS_INFORMATION process{};
    if (!CreateProcessW(engine.c_str(), command.data(), nullptr, nullptr, FALSE, 0,
                        nullptr, game.c_str(), &startup, &process))
        return GetLastError();
    CloseHandle(process.hThread);
    WaitForSingleObject(process.hProcess, INFINITE);
    DWORD code = 1;
    GetExitCodeProcess(process.hProcess, &code);
    CloseHandle(process.hProcess);
    return static_cast<int>(code);
}
