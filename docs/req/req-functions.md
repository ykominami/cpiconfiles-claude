# 要件定義書

## はじめに

本ドキュメントは、アイコンファイル管理システム（icon-file-group-manager）の要件を定義する。
本システムは、指定ディレクトリ配下に存在するアイコンファイルをグループ単位で管理し、スナップショットによる履歴管理、および指定条件に合致するアイコンファイルのコピー機能を提供する。

## 用語集

- **Icon_File**: アイコンとして使用される画像ファイル（PNG、SVG 等）。ファイルパスと SHA256 ハッシュ値の組で一意に識別される。
- **Icon_File_Group**: 同じ種類の複数サイズのアイコンファイル群をまとめた論理的な単位。
- **Source_Icon_File_Group**: コピー元の Icon_File_Group。
- **Destination_Directory**: コピー元の Icon_File_Group のコピー先となるディレクトリ。コピー後は、コピー先の Icon_File_Group のディレクトリパスになる。複数の Icon_File_Group のコピー先になることもある。
- **Scan_Target_Directory**: スキャン対象ディレクトリ。
- **Scan_Target_Directory_Table**: Scan_Target_Directory に関する情報をエントリーとして持つ管理表。Scan_Target_Directory_ID でエントリーを識別する。各エントリーは、その中に含む Scan_Target_Directory へのパスが異なっていなければならない。
- **Scan_Target_Directory_ID**: Scan_Target_Directory を Scan_Target_Directory_Table 上で一意に識別する番号。0 から始まる。
- **Snapshot_Top_Directory**: すべての Snapshot_Directory を格納するディレクトリ。また Scan_Target_Directory_Table、Global_Icon_File_Group_Table も格納する。
- **Global_Icon_File_Group_Table**: 各 Snapshot_Directory 下の最新の Individual_Snapshot_Directory へのパスを持つ。ここを経由してすべての Icon_File_Group に対する操作を行う。
- **Snapshot_Directory**: Scan_Target_Directory に対しスキャンを行って取得した Individual_Snapshot を格納するディレクトリ。Snapshot_History も格納する。ディレクトリ名は Snapshot_Directory_ID とする。Individual_Snapshot に関するメタデータを保持する Snapshot_Table も格納する。
- **Snapshot_Directory_ID**: 対応する Scan_Target_Directory を識別する Scan_Target_Directory_ID と同一の値を用いる。
- **Individual_Snapshot**: Scan_Target_Directory をスキャンして取得した、Icon_File_Group をまとめた論理的な単位。
- **Individual_Snapshot_Directory**: Individual_Snapshot に対応するディレクトリ。ディレクトリ名は Individual_Snapshot_ID。Individual_Snapshot に含まれる Icon_File_Group に関する情報を保持する Icon_File_Group_Table、およびその Icon_File_Group に含まれる Icon_File に関する情報を保持する Icon_File_Table と Icon_File_Group_Item_Table を格納する。
- **Snapshot_Table**: Snapshot_Directory に含まれる Individual_Snapshot に関する情報をエントリーとして持つ管理表。Individual_Snapshot_ID でエントリーを識別する。各エントリーは、その中に含む Individual_Snapshot の更新日時が異なっていなければならない。また、Individual_Snapshot_ID の値がより大きいエントリーに含まれる更新日時の方が新しくなければならない。
- **Individual_Snapshot_ID**: Snapshot_Directory 内で Individual_Snapshot を作成した回数。1 から始まる。
- **SHA256**: ファイル内容の整合性検証に使用する 256 ビットのハッシュ値。
- **Copy_Mapping**: コピー元 Icon_File_Group とコピー先 Icon_File_Group の対応関係。それぞれの Icon_File_Group_ID の組として表される。
- **Copy_Mapping_ID**: Copy_Mapping を Copy_Mapping_Table 上で一意に識別する番号。0 から始まる。
- **Copy_Mapping_Table**: Copy_Mapping に関する情報をエントリーとして持つ管理表。Copy_Mapping_ID でエントリーを識別する。各エントリーは、その中に含むコピー元 Icon_File_Group_ID と コピー先 Icon_File_Group_ID の組が異なっていなければならない。
- **Manager**: 本システム全体を指す名称。
- **Icon_File_ID**: 1個の Icon_File を Icon_File_Table 上で一意に識別する番号。0 から始まる。
- **Icon_File_Table**: Icon_File に関する情報をエントリーとして持つ管理表。Icon_File_ID でエントリーを識別する。各エントリーは、その中に含むファイルパスと SHA256 ハッシュ値の組が異なっていなければならない。
- **Icon_File_Group_ID**: Icon_File_Group を Icon_File_Group_Table 上で一意に識別する番号。0 から始まる。
- **Icon_File_Group_Table**: Icon_File_Group に関する情報をエントリーとして持つ管理表。Icon_File_Group_ID でエントリーを識別する。各エントリーは、その中に含む Icon_File_Group のディレクトリへのパスと、Icon_File_Group に属する Icon_File 群に共通するファイル名のプレフィックスの組が異なっていなければならない。
- **Icon_File_Group_Item_Table**: Icon_File_Group に属する Icon_File との対応関係管理表。エントリーは、Icon_File_Group_ID と、それに属する Icon_File 群のうちの 1個の Icon_File の Icon_File_ID の組である。1つの Icon_File_Group に対し、Icon_File_Group に属する Icon_File の個数と同じ個数のエントリーが存在する。

---

## 要件

### 要件 1: アイコンファイルの識別

**ユーザーストーリー:** アイコンファイルをファイルパスと内容の両面から一意に識別したい。それにより、ファイル名が同じでも内容が異なるファイルを区別できる。

#### 受け入れ基準
- ファイル単位で `ファイルパス + SHA256` により一意識別できること。
- 同一パスで内容が異なる場合に別物として扱われること。
- 同じパスで同じ内容（同一SHA256）の場合に同一として扱われること。

### 要件 2: Icon_File_Group 管理

**ユーザーストーリー:** 同じ種類の複数サイズのアイコンファイルをグループとして管理したい。それにより、サイズ違いのアイコンを一括して扱える。

#### 受け入れ基準
 
- スキャン結果から、ディレクトリと共通プレフィックスにより同種（サイズ違い）を同一 `Icon_File_Group` として同定できること。
- `Icon_File_Group` は 1個以上の `Icon_File` を関連付けること。
- 各 `Icon_File` はピクセル単位の幅・高さ情報を保持すること。
- 同一グループ内で同一サイズ（幅・高さが同一）の重複があればエラーになること。

### 要件 3: 指定ディレクトリのスキャン

**ユーザーストーリー:** Scan_Target_Directory 下のアイコンファイルを自動的に検出したい。それにより、手動でファイルを登録する手間を省ける。

#### 受け入れ基準

 
- `Scan_Target_Directory` を再帰的にスキャンし、アイコンファイルを検出できること。
- 検出した各アイコンについて SHA256 を計算し、一覧として返せること。
- 各アイコンの画像解析（幅・高さ取得）が行われること。
- `Scan_Target_Directory` が存在しない場合はエラーになること。
- `Scan_Target_Directory` が空の場合は空の一覧を返すこと。
- 画像解析に失敗した場合はエラーになること。

### 要件 4: Individual_Snapshot 管理

**ユーザーストーリー:** Scan_Target_Directory 下に存在する、特定時点の Icon_File_Group 群の状態を Individual_Snapshot として記録したい。。Global_Icon_File_Group が常に最新の Indivisual_Snapshot を指すようにする。

#### 受け入れ基準
 
- `Individual_Snapshot` はスナップショット取得時点の `Icon_File_Group` 群の状態を記録すること。
- `Individual_Snapshot` は「Scan_Target_Directory のパス + Individual_Snapshot_ID」で識別できること。
- 同一 `Scan_Target_Directory` への連続取得で `Individual_Snapshot_ID` が単調増加すること。
- `Snapshot_Directory` 配下に取得日時を記録すること。
- `Global_Icon_File_Group_Table` は常に最新の `Individual_Snapshot` を指すこと。

### 要件 6: Icon_File_Group の一覧表示・選択

**ユーザーストーリー:** Globa_Icon_File_Group_Table を介して、一覧条件に合致した Icon_File_Group と個数を表示したい。Icon_File_Group の一覧から 1つだけ選択できる。Icon_File_Group を選択した場合は「要件 8: アイコンファイルのコピー機能」でのコピー対象とする。

#### 受け入れ基準
 
- `Global_Icon_File_Group_Table` を参照し、一覧条件に合致する `Icon_File_Group` を表示できること。
- 表示結果として合致件数も示せること。
- 選択は最大1件であり、複数選択にならないこと。
- すべて未選択にすることができること。
- 選択された `Icon_File_Group` が「要件8: コピー機能」のコピー対象（Source側）として扱われること。

### 要件 7: Source_Icon_File_Group の無作為抽出
**ユーザーストーリー:** 「要件 6: Icon_File_Group の一覧表示・選択」とは異なる手段として、指定されたサイズ群を含む Icon_File_Group を 1個だけ無作為抽出する方法を提供する。無作為抽出した Icon_File_Group を「要件 8: アイコンファイルのコピー機能」での Source_Icon_File_Group とする。無作為抽出する場合、1回もコピーされなかった Icon_File_Group を選ぶ。

#### 受け入れ基準
- 指定されたサイズ群をすべて含む `Icon_File_Group` から、未コピー対象を除いた候補集合の中で 1件を無作為抽出できること。
- 候補が0件の場合はエラーになること。
- 無作為抽出で得た `Icon_File_Group` が「要件8: コピー機能」の `Source_Icon_File_Group` になること。

### 要件 8: アイコンファイルのコピー機能

**ユーザーストーリー:** 指定された Source_Icon_File_Group を Destination_Directory にコピーしたい。それにより、必要なサイズのアイコンを別の場所に配置できる。

#### 受け入れ基準
- 指定された `Source_Icon_File_Group` の配下 `Icon_File` を `Destination_Directory` にコピーできること。
- `Destination_Directory` に対応するコピー先 `Icon_File_Group` が未存在なら作成（割当・登録）されること。
- コピー完了後、コピー先各 `Icon_File` の SHA256 がコピー元と一致することを検証できること。
- `Destination_Directory` が存在しない場合は作成してからコピーすること。

### 要件 9: データの永続化

**ユーザーストーリー:** 管理データをファイルに保存・読み込みしたい。それにより、プロセスを再起動しても管理状態を維持できる。

#### 受け入れ基準
- 保存により管理データが永続化されること（ファイルに書き込まれること）。
- 読み込みにより保存前と同一の管理状態が復元できること。
- 保存したデータが破損している場合はエラーになること。
