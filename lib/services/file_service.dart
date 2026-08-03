import 'dart:io';

import 'package:path_provider/path_provider.dart';

class FileService {
  Future<Directory> _getDirectory() async {
    return await getApplicationDocumentsDirectory();
  }

  Future<List<String>> getNotes() async {
    final dir = await _getDirectory();

    final files = dir.listSync();

    final names = <String>{};

    for (final file in files) {
      final path = file.path.split('/').last;

      if (path.endsWith(".rough.md")) {
        names.add(path.replaceAll(".rough.md", ""));
      }

      if (path.endsWith(".notes.md")) {
        names.add(path.replaceAll(".notes.md", ""));
      }
    }

    final list = names.toList();

    list.sort();

    return list;
  }

  Future<List<FileSystemEntity>> getFiles() async {
    final dir = await _getDirectory();

    final files = dir
        .listSync()
        .where(
          (file) =>
              file.path.endsWith(".rough.md") ||
              file.path.endsWith(".notes.md"),
        )
        .toList();

    files.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));

    return files;
  }

  Future<String> getNextUntitledName() async {
    final dir = await _getDirectory();

    int number = 1;

    while (true) {
      final baseName = number == 1 ? "Untitled" : "Untitled $number";

      final rough = File("${dir.path}/$baseName.rough.md");

      if (!await rough.exists()) {
        return baseName;
      }

      number++;
    }
  }

  Future<File> createRough(String name) async {
    final dir = await _getDirectory();

    final file = File("${dir.path}/$name.rough.md");

    if (!await file.exists()) {
      await file.create(recursive: true);
    }

    return file;
  }

  Future<File> createNotes(String name) async {
    final dir = await _getDirectory();

    final file = File("${dir.path}/$name.notes.md");

    if (!await file.exists()) {
      await file.create(recursive: true);
    }

    return file;
  }

  Future<void> write(String filename, String content) async {
    final dir = await _getDirectory();

    final file = File("${dir.path}/$filename");

    await file.writeAsString(content);
  }

  Future<String> read(String filename) async {
    final dir = await _getDirectory();

    final file = File("${dir.path}/$filename");

    if (!await file.exists()) {
      return "";
    }

    return await file.readAsString();
  }

  Future<void> rename(String oldName, String newName) async {
    final dir = await _getDirectory();

    final oldRough = File("${dir.path}/$oldName.rough.md");
    final oldNotes = File("${dir.path}/$oldName.notes.md");

    if (await oldRough.exists()) {
      await oldRough.rename("${dir.path}/$newName.rough.md");
    }

    if (await oldNotes.exists()) {
      await oldNotes.rename("${dir.path}/$newName.notes.md");
    }
  }

  Future<void> delete(String name) async {
    final dir = await _getDirectory();

    final rough = File("${dir.path}/$name.rough.md");
    final notes = File("${dir.path}/$name.notes.md");

    if (await rough.exists()) {
      await rough.delete();
    }

    if (await notes.exists()) {
      await notes.delete();
    }
  }

  Future<String> createNewNote() async {
    final name = await getNextUntitledName();

    await createRough(name);
    await createNotes(name);

    return name;
  }

  String getBaseName(String fileName) {
    return fileName.replaceAll(".rough.md", "").replaceAll(".notes.md", "");
  }

  Future<Directory> getDirectory() async {
    return await _getDirectory();
  }
}
