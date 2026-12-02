// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// 用 Win32 原生 GetOpenFileNameW 选择 cookies.txt，避免新增 file_picker 依赖。
/// 只在 Windows 上可用；其他平台返回 null。
class CookiePicker {
  CookiePicker._();

  static final DynamicLibrary _comdlg = DynamicLibrary.open('comdlg32.dll');

  /// 打开「选择 cookies.txt」对话框，返回选中路径；取消返回 null。
  static String? pickCookieFile() {
    if (!Platform.isWindows) return null;

    final ofn = calloc<_OpenFileNameW>();
    // lpstrFile 必须预先清零，否则对话框可能把残留内容当成初始文件名。
    final file = calloc<Uint16>(1024);
    // filter 必须是纯 ASCII 且以双 NUL 结尾。中文描述在部分系统上会让
    // 通用对话框的字符串表解析失败，导致 .txt 过滤项识别不到。
    final filter =
        'Text Files (*.txt)\0*.txt\0All Files (*.*)\0*.*\0\0'.toNativeUtf16();
    final title = 'Select YouTube cookies.txt'.toNativeUtf16();

    // 默认打开用户目录，减少"找不到文件"的情况。
    Pointer<Utf16>? initialDir;
    final userHome = Platform.environment['USERPROFILE'];
    if (userHome != null && userHome.isNotEmpty) {
      initialDir = userHome.toNativeUtf16();
    }

    try {
      ofn.ref
        ..lStructSize = sizeOf<_OpenFileNameW>()
        ..hwndOwner = nullptr
        ..hInstance = nullptr
        ..lpstrFilter = filter
        ..nFilterIndex = 1
        ..lpstrFile = file.cast<Utf16>()
        ..nMaxFile = 1024
        ..lpstrTitle = title
        ..lpstrInitialDir = initialDir ?? nullptr
        // OFN_HIDEREADONLY(0x4) | OFN_PATHMUSTEXIST(0x800) |
        // OFN_FILEMUSTEXIST(0x1000) | OFN_EXPLORER(0x80000) |
        // OFN_LONGNAMES(0x200000)。
        // 之前误把 0x1000 当成 EXPLORER，缺 OFN_EXPLORER 会退化成
        // 老式对话框，filter 过滤项识别不到 .txt。
        ..Flags = 0x00000004 |
            0x00000800 |
            0x00001000 |
            0x00080000 |
            0x00200000;

      final result = _getOpenFileName(ofn.cast());
      if (result == 0) return null;
      final selected = file.cast<Utf16>().toDartString();
      return selected.trim().isEmpty ? null : selected;
    } finally {
      calloc.free(ofn);
      calloc.free(file);
      calloc.free(filter);
      calloc.free(title);
      if (initialDir != null) calloc.free(initialDir);
    }
  }

  static final _getOpenFileName = _comdlg.lookupFunction<
      Int32 Function(Pointer<Void>),
      int Function(Pointer<Void>)>('GetOpenFileNameW');
}

/// OPENFILENAMEW 结构（Win32 SDK 标准布局）。
/// 注意 Unicode 版本里字符串字段全部是 wchar_t*（Uint16）。
final class _OpenFileNameW extends Struct {
  @Uint32()
  external int lStructSize;

  external Pointer<Void> hwndOwner;

  external Pointer<Void> hInstance;

  external Pointer<Utf16> lpstrFilter;

  external Pointer<Utf16> lpstrCustomFilter;

  @Uint32()
  external int nMaxCustFilter;

  @Uint32()
  external int nFilterIndex;

  external Pointer<Utf16> lpstrFile;

  @Uint32()
  external int nMaxFile;

  external Pointer<Utf16> lpstrFileTitle;

  @Uint32()
  external int nMaxFileTitle;

  external Pointer<Utf16> lpstrInitialDir;

  external Pointer<Utf16> lpstrTitle;

  @Uint32()
  external int Flags;

  @Uint16()
  external int nFileOffset;

  @Uint16()
  external int nFileExtension;

  external Pointer<Utf16> lpstrDefExt;

  @IntPtr()
  external int lCustData;

  external Pointer<Void> lpfnHook;

  external Pointer<Utf16> lpTemplateName;

  external Pointer<Void> pvReserved;

  @Uint32()
  external int dwReserved;

  @Uint32()
  external int FlagsEx;
}
