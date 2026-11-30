# copy_tree

指定フォルダの中身を、ディレクトリ構造を保ったまま別フォルダへコピーするWindowsバッチ。
`copy_tree.bat` 1つだけで動く（PowerShellを内蔵）。コピーにはWindows標準の `robocopy` を使う。

## 使い方

```
copy_tree.bat [コピー元] [コピー先]
```

- 例: `copy_tree.bat D:\data E:\backup\data`
- 引数省略時は bat 先頭の `CFG_SOURCE` / `CFG_DEST` を使用
- 空フォルダもコピーされる
- コピー先に同名ファイルがある場合は上書きされるが、コピー元に無いファイルは削除されない

## 除外設定

`copy_tree.bat` 先頭の `CFG_EXCLUDE_DIRS` に、コピーしないディレクトリを `;` 区切りで書く。

```
set "CFG_EXCLUDE_DIRS=temp;cache;old\backup"
```

- `temp` のように名前だけ書くと、全階層にある同名ディレクトリを除外
- `old\backup` のように `\` を含めて書くと、コピー元からの相対パスとして除外
- `D:\data\cache` のような絶対パスも指定可
- 除外したディレクトリ内にあるファイルとサブディレクトリはすべてコピーされない

## 設定

| 変数 | 説明 |
|---|---|
| `CFG_SOURCE` | コピー元フォルダ。第1引数で上書き |
| `CFG_DEST` | コピー先フォルダ。第2引数で上書き |
| `CFG_EXCLUDE_DIRS` | 除外ディレクトリ。`;` 区切り |

相対パスは bat ファイルのあるフォルダ基準。
コピー先をコピー元の中に指定した場合は、無限にコピーし続けないようエラーで止める。
