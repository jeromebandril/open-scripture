#include "system_fonts_channel.h"
#include <windows.h>
#include <dwrite.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <wrl/client.h>

#include <string>
#include <vector>

#pragma comment(lib, "dwrite.lib")

namespace {

  std::string WideToUtf8(const std::wstring& wide) {
    if (wide.empty()) return {};
    const int size = ::WideCharToMultiByte(
        CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
        nullptr, 0, nullptr, nullptr);
    std::string out(size, '\0');
    ::WideCharToMultiByte(
        CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
        out.data(), size, nullptr, nullptr);
    return out;
  }

  std::vector<std::string> ListFontFamilies() {
    using Microsoft::WRL::ComPtr;
    std::vector<std::string> families;

    ComPtr<IDWriteFactory> factory;
    if (FAILED(::DWriteCreateFactory(
            DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory),
            reinterpret_cast<IUnknown**>(factory.GetAddressOf())))) {
      return families;
    }

    // TRUE = check for fonts installed since the collection was last built.
    ComPtr<IDWriteFontCollection> collection;
    if (FAILED(factory->GetSystemFontCollection(collection.GetAddressOf(),
                                                TRUE))) {
      return families;
    }

    const UINT32 count = collection->GetFontFamilyCount();
    families.reserve(count);
    for (UINT32 i = 0; i < count; ++i) {
      ComPtr<IDWriteFontFamily> family;
      if (FAILED(collection->GetFontFamily(i, family.GetAddressOf()))) continue;

      ComPtr<IDWriteLocalizedStrings> names;
      if (FAILED(family->GetFamilyNames(names.GetAddressOf()))) continue;

      // Prefer the English name; fall back to the first one available.
      UINT32 index = 0;
      BOOL exists = FALSE;
      names->FindLocaleName(L"en-us", &index, &exists);
      if (!exists) index = 0;

      UINT32 length = 0;
      if (FAILED(names->GetStringLength(index, &length))) continue;
      std::wstring name(length + 1, L'\0');
      if (FAILED(names->GetString(index, name.data(), length + 1))) continue;
      name.resize(length);

      families.push_back(WideToUtf8(name));
    }
    return families;
  }
} 

void RegisterSystemFontsChannel(flutter::BinaryMessenger* messenger) {
 flutter::MethodChannel<flutter::EncodableValue> channel(
      messenger, "app/system_fonts",
      &flutter::StandardMethodCodec::GetInstance());

  channel.SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        if (call.method_name() == "listFamilies") {
          flutter::EncodableList list;
          for (const auto& name : ListFontFamilies()) {
            list.push_back(flutter::EncodableValue(name));
          }
          result->Success(flutter::EncodableValue(std::move(list)));
        } else {
          result->NotImplemented();
        }
      });
}