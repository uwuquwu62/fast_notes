unit uMainForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  CheckLst, Types, LCLType, Themes, LCLIntf, ComCtrls, Menus, Buttons,
  IniFiles, uSettings;

const
  NAME_PROGRAMM = 'uwuquwu_fast_list';
  NAME_DATA = 'data.txt';

  // Отступы (подгони под свой дизайн)
  LEFT_MARGIN  = 4;   // отступ от левого края до чекбокса
  CHECK_WIDTH  = 20;  // ширина чекбокса
  TEXT_MARGIN  = 6;   // отступ от чекбокса до текста
  TOP_MARGIN   = 2;   // отступ сверху/снизу внутри строки

type

  { TMainForm }

  TMainForm = class(TForm)
    CheckListBox: TCheckListBox;
    edtText: TEdit;
    ImageList: TImageList;
    miTrayIconFormStyle: TMenuItem;
    miCLBDel: TMenuItem;
    miTrayIconClose: TMenuItem;
    pBottom: TPanel;
    pmTrayIcon: TPopupMenu;
    pmCheckListBox: TPopupMenu;
    pTop: TPanel;
    Separator1: TMenuItem;
    sbtnSettings: TSpeedButton;
    TrayIcon: TTrayIcon;
    procedure CheckListBoxDblClick(Sender: TObject);
    procedure CheckListBoxDrawItem(Control: TWinControl; Index: Integer;
      ARect: TRect; State: TOwnerDrawState);
    procedure CheckListBoxMeasureItem(Control: TWinControl; Index: Integer;
      var AHeight: Integer);
    procedure CheckListBoxMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure CheckListBoxMouseEnter(Sender: TObject);
    procedure CheckListBoxMouseLeave(Sender: TObject);
    procedure CheckListBoxMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure CheckListBoxMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure CheckListBoxResize(Sender: TObject);
    procedure edtTextKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState
      );
    procedure edtTextMouseEnter(Sender: TObject);
    procedure edtTextMouseLeave(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormMouseEnter(Sender: TObject);
    procedure FormMouseLeave(Sender: TObject);
    procedure FormWindowStateChange(Sender: TObject);
    procedure miCLBDelClick(Sender: TObject);
    procedure miCLBFontClick(Sender: TObject);
    procedure miTrayIconCloseClick(Sender: TObject);
    procedure miTrayIconFormStyleClick(Sender: TObject);
    procedure pmCheckListBoxClose(Sender: TObject);
    procedure pmCheckListBoxPopup(Sender: TObject);
    procedure pTopMouseEnter(Sender: TObject);
    procedure pTopMouseLeave(Sender: TObject);
    procedure sbtnSettingsClick(Sender: TObject);
    procedure TrayIconDblClick(Sender: TObject);
  private
    { Текст редактируется или новый }
    FChangeText: Boolean;
    { Индекс редактируемого элемента }
    FIndexChange: Integer;

    { Прозрачность }
    FAlphaBlendValue: Integer;
    { Не учитывать прозрачность при фокусе }
    FNotAlphaBlendValueFocused: Boolean;

    FMouseIsDown: Boolean;
    FStartX, FStartY: Integer;
    FFormPosX, FFormPosY: Integer;
    {Вызвано контекстное меню. Для глюка с прозрачностю.}
    FPopupMenuClick: Boolean;

    {Полный путь до файла с заметками, Путь до каталога хранения временных
    данных}
    FFullPath, FPath: String;

    FSettingsForm: TSettingsForm;

    procedure SaveCheckListToFile;
    procedure LoadCheckListFromFile;
    procedure SaveSettings;
    procedure LoadSettings;
    procedure SetAlphaBlendValue(AValue: Integer);

    //procedure UpdateTrayIconWithNumber(AIcon: TTrayIcon; Value: Integer);

    function MeasureTextHeight(const TextStr: string; ACanvas: TCanvas; MaxWidth: Integer): Integer;
  public
    property ABValue: Integer read FAlphaBlendValue write SetAlphaBlendValue;
    property NotABValueFocused: Boolean read FNotAlphaBlendValueFocused write FNotAlphaBlendValueFocused;
  end;

var
  MainForm: TMainForm;


implementation

{$R *.lfm}

{ TMainForm }


procedure TMainForm.edtTextKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  S: String;
begin

  case Key of
    VK_RETURN:
      begin

        S := edtText.Text;
        if not S.IsEmpty then
        begin

          if not FChangeText then
          begin
            S := '[' + FormatDateTime('dd.mm.yyyy hh:nn:ss', Now) + '] '+ S;
            CheckListBox.Items.Add(S);
            //UpdateTrayIconWithNumber(TrayIcon, CheckListBox.Count);
          end else
          begin
            if FIndexChange >= 0 then
              CheckListBox.Items[FIndexChange] := S;
          end;

        end;

        FChangeText := False;
        edtText.Text := '';
      end;
  end;

end;

procedure TMainForm.edtTextMouseEnter(Sender: TObject);
begin
  if FNotAlphaBlendValueFocused then AlphaBlendValue := 255;
end;

procedure TMainForm.edtTextMouseLeave(Sender: TObject);
begin
  AlphaBlendValue := FAlphaBlendValue;
end;

procedure TMainForm.CheckListBoxDrawItem(Control: TWinControl; Index: Integer;
  ARect: TRect; State: TOwnerDrawState);
var
  Txt: string;
  CSize: TSize;
  Details: TThemedElementDetails;
  CheckBoxState: TThemedButton;
  CheckBoxRect, TextRect: TRect;
  TextTop: Integer;
  SaveRect: TRect;
  AState: TOwnerDrawState;
  Flags: Cardinal;
begin
  AState := State;
  SaveRect := ARect; // сохраняем оригинальный прямоугольник

  with CheckListBox do
  begin
    Txt := Items[Index];

    // 1. Заливка фона строки
    if odSelected in AState then
      Canvas.Brush.Color := clHighlight
    else
      Canvas.Brush.Color := Parent.Color; //Canvas.Brush.Color := clWindow;
    Canvas.FillRect(ARect);

    // 2. Определяем состояние чекбокса
    if Checked[Index] then
      CheckBoxState := tbCheckBoxCheckedNormal
    else CheckBoxState := tbCheckBoxUncheckedNormal;

    // 3. Получаем детали и размер чекбокса из темы
    Details := ThemeServices.GetElementDetails(CheckBoxState);
    CSize := ThemeServices.GetDetailSize(Details);

    // 4. Вычисляем позицию чекбокса (слева, по центру по вертикали)
    CheckBoxRect := Bounds(
      SaveRect.Left + 4,
      //SaveRect.Top + TOP_MARGIN,
      Trunc((SaveRect.Top + SaveRect.Bottom - CSize.cy) / 2),
      CSize.cx,
      CSize.cy
    );

    // 5. Рисуем чекбокс через ThemeServices
    ThemeServices.DrawElement(Canvas.Handle, Details, CheckBoxRect, nil);

    // 6. Настраиваем шрифт: зачёркивание только для отмеченных
    Canvas.Font.Assign(Font);
    if Checked[Index] then
      Canvas.Font.Style := Canvas.Font.Style + [fsStrikeOut]
    else
      Canvas.Font.Style := Canvas.Font.Style - [fsStrikeOut];

    // 7. Цвет текста
    if odSelected in AState then
      Canvas.Font.Color := clHighlightText
    else
      Canvas.Font.Color := clWindowText;

    TextRect := Rect(
      CheckBoxRect.Right + TEXT_MARGIN,
      ARect.Top + TOP_MARGIN,
      ARect.Right - 2,
      ARect.Bottom - TOP_MARGIN
    );

    // bsClear, чтобы не было белого фона за текстом
    Canvas.Brush.Style := bsClear;

    Flags := DT_WORDBREAK or DT_NOPREFIX;
    LCLIntf.DrawText(
      Canvas.Handle,
      PChar(Txt),
      Length(Txt),
      TextRect,
      Flags
    );

    {
    // 8. Центрируем текст по вертикали
    //TextTop := SaveRect.Top +
    //  (SaveRect.Bottom - SaveRect.Top - Canvas.TextHeight(Txt)) div 2;
    TextTop := SaveRect.Top + TOP_MARGIN;

    // 9. Рисуем текст справа от чекбокса
    Canvas.Brush.Style := bsClear;
    Canvas.TextOut(CheckBoxRect.Right + TEXT_MARGIN, TextTop, Txt);
    }
  end;

end;

procedure TMainForm.CheckListBoxDblClick(Sender: TObject);
begin

  FIndexChange := CheckListBox.ItemIndex;
  if FIndexChange >= 0 then
  begin
    FChangeText := True;
    edtText.Text := CheckListBox.Items[CheckListBox.ItemIndex];
  end;

end;

procedure TMainForm.CheckListBoxMeasureItem(Control: TWinControl;
  Index: Integer; var AHeight: Integer);
var
  Txt: string;
  TextWidth, LineHeight: Integer;
  R: TRect;
  Flags: Cardinal;
  CalcHeight: Integer;
begin
  if Index < 0 then Exit;

  Txt := CheckListBox.Items[Index];
  if Txt = '' then
  begin
    AHeight := 24;
    Exit;
  end;

  // Ширина области под текст
  TextWidth := CheckListBox.ClientWidth
              - LEFT_MARGIN - CHECK_WIDTH - TEXT_MARGIN - 4;

  if TextWidth < 20 then
    TextWidth := 20;

  // Прямоугольник "нулевевой" высоты — DrawText с DT_CALCRECT
  // посчитает нужную высоту
  R := Rect(0, 0, TextWidth, 0);

  Flags := DT_WORDBREAK or DT_CALCRECT or DT_NOPREFIX;

  // Важно: используем шрифт компонента
  CheckListBox.Canvas.Font.Assign(CheckListBox.Font);

  CalcHeight := LCLIntf.DrawText(
    CheckListBox.Canvas.Handle,
    PChar(Txt),
    Length(Txt),
    R,
    Flags
  );

  // DrawText с DT_CALCRECT модифицирует R.Bottom — там итоговая высота
  if CalcHeight > 0 then
    AHeight := R.Bottom + TOP_MARGIN * 2
  else AHeight := 24;

  // Минимальная высота — чтобы чекбокс поместился
  if AHeight < 24 then
    AHeight := 24;
end;

procedure TMainForm.CheckListBoxMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
  begin
    FMouseIsDown := True;
    FStartX := X;
    FStartY := Y;
  end;
end;

procedure TMainForm.CheckListBoxMouseEnter(Sender: TObject);
begin
  if FNotAlphaBlendValueFocused then AlphaBlendValue := 255;
end;

procedure TMainForm.CheckListBoxMouseLeave(Sender: TObject);
begin
  AlphaBlendValue := FAlphaBlendValue;
end;

procedure TMainForm.CheckListBoxMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
begin

  if FMouseIsDown then
  begin
    // Двигаем форму относительно точки клика на панели
    MainForm.Left := MainForm.Left + (X - FStartX);
    MainForm.Top := MainForm.Top + (Y - FStartY);
  end;

end;

procedure TMainForm.CheckListBoxMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
   if Button = mbLeft then
     FMouseIsDown := False;
end;

procedure TMainForm.CheckListBoxResize(Sender: TObject);
begin
  // Переключение стиля заставляет виджетсет заново измерить все строки
  CheckListBox.Style := lbOwnerDrawFixed;
  CheckListBox.Style := lbOwnerDrawVariable;
  CheckListBox.Invalidate;
  //CheckListBox.Invalidate;
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin

  //Изолированная подпапка (чтобы не засорять Temp мусором от разных приложений)
  FPath := GetEnvironmentVariable('APPDATA') + '\' + NAME_PROGRAMM + '\';
  if not DirectoryExists(FPath) then
    ForceDirectories(FPath);

  //Полный путь к файлу с данными
  FFullPath := IncludeTrailingPathDelimiter(FPath) + NAME_DATA;

  LoadCheckListFromFile;
  LoadSettings;

  FPopupMenuClick := False;
  //TrayIcon.Visible := False;

end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FSettingsForm);
  SaveCheckListToFile;
  SaveSettings;
end;

procedure TMainForm.FormMouseEnter(Sender: TObject);
begin
  if FNotAlphaBlendValueFocused then AlphaBlendValue := 255;
end;

procedure TMainForm.FormMouseLeave(Sender: TObject);
begin
  AlphaBlendValue := FAlphaBlendValue;
end;

procedure TMainForm.FormWindowStateChange(Sender: TObject);
begin
  {
  if WindowState = wsMinimized then
  begin
    Hide;
    CheckListBox.Invalidate;
  end;
  }
end;

procedure TMainForm.miCLBDelClick(Sender: TObject);
begin
  if CheckListBox.ItemIndex >= 0 then
    if CheckListBox.Selected[CheckListBox.ItemIndex] then
      CheckListBox.DeleteSelected;
end;

procedure TMainForm.miCLBFontClick(Sender: TObject);
var
  I: Integer;
begin

  {
  I := CheckListBox.ItemIndex;
  if I >= 0 then
    if CheckListBox.Selected[I] then
      if ColorDialog.Execute then
      begin
        //CheckListBox.Items.InsertObject(I, CheckListBox.Items[i], TObject(ColorDialog.Color));
      end;
   }
end;

procedure TMainForm.miTrayIconCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.miTrayIconFormStyleClick(Sender: TObject);
begin
   miTrayIconFormStyle.Checked := not miTrayIconFormStyle.Checked;
   if miTrayIconFormStyle.Checked then
     MainForm.FormStyle := fsSystemStayOnTop
   else MainForm.FormStyle := fsNormal;
end;

procedure TMainForm.pmCheckListBoxClose(Sender: TObject);
begin
  FPopupMenuClick := False;
end;

procedure TMainForm.pmCheckListBoxPopup(Sender: TObject);
begin
  if CheckListBox.Count < 0 then Exit;
  FPopupMenuClick := True;
end;

procedure TMainForm.pTopMouseEnter(Sender: TObject);
begin
  if FNotAlphaBlendValueFocused then AlphaBlendValue := 255;
end;

procedure TMainForm.pTopMouseLeave(Sender: TObject);
begin
  AlphaBlendValue := FAlphaBlendValue;
end;

{ Открытие окна настроек }
procedure TMainForm.sbtnSettingsClick(Sender: TObject);
begin

  if not Assigned(FSettingsForm) then
    FSettingsForm := TSettingsForm.Create(nil);

  FSettingsForm.cbAlphaBalandFocused.Checked := FNotAlphaBlendValueFocused;
  FSettingsForm.TrackBar.Position := FAlphaBlendValue;

  FSettingsForm.Show;

end;

procedure TMainForm.TrayIconDblClick(Sender: TObject);
begin
  if WindowState = wsNormal then
  begin
    Hide;
    WindowState := wsMinimized;
  end else
  begin
    Show; // Показываем окно
    WindowState := wsNormal; // Разворачиваем
  end;
end;

procedure TMainForm.SaveCheckListToFile;
var
  i: Integer;
  SL: TStringList;
  Line, FullPath: string;
begin

  SL := TStringList.Create;
  try
    SL.BeginUpdate;
    try
      for i := 0 to CheckListBox.Count - 1 do
      begin
        // Формат строки: "1|Текст строки" или "0|Текст строки"
        if CheckListBox.Checked[i] then
          Line := '1'
        else
          Line := '0';

        Line := Line + '|' + CheckListBox.Items[i];
        SL.Add(Line);
      end;

      // UTF-8, чтобы корректно работали кириллические тексты
      SL.SaveToFile(FFullPath, TEncoding.UTF8);
    finally
      SL.EndUpdate;
    end;
  finally
    SL.Free;
  end;
end;

procedure TMainForm.LoadCheckListFromFile;
var
  SL: TStringList;
  i: Integer;
  Parts: TStringList;
  IsChecked: Boolean;
  FullPath: String;
begin
  if not FileExists(FFullPath) then Exit;

  SL := TStringList.Create;
  try
    SL.LoadFromFile(FFullPath, TEncoding.UTF8);

    CheckListBox.Clear;
    Parts := TStringList.Create;
    try
      Parts.Delimiter := '|';
      Parts.StrictDelimiter := True;

      for i := 0 to SL.Count - 1 do
      begin
        Parts.DelimitedText := SL[i];
        if Parts.Count >= 2 then
        begin
          IsChecked := (Parts[0] = '1');
          CheckListBox.Items.Add(Parts[1]);
          CheckListBox.Checked[CheckListBox.Count - 1] := IsChecked;
        end;
      end;
    finally
      Parts.Free;
    end;
  finally
    SL.Free;
  end;

end;

procedure TMainForm.SaveSettings;
var
  Ini: TIniFile;
  SettingsPath: string;
begin
  Ini := TIniFile.Create(FPath + 'settings.ini');
  try
    // Сохраняем положение и размер
    Ini.WriteInteger('Window', 'Left', Left);
    Ini.WriteInteger('Window', 'Top', Top);
    Ini.WriteInteger('Window', 'Width', Width);
    Ini.WriteInteger('Window', 'Height', Height);

    // Опционально: сохраняем состояние окна (нормальное/свёрнутое/развёрнутое)
    Ini.WriteInteger('Window', 'State', Integer(WindowState));

    Ini.WriteBool('Window', 'FormStyle', miTrayIconFormStyle.Checked);
    Ini.WriteInteger('Window', 'AlphaBlendValue', AlphaBlendValue);
    Ini.WriteBool('Window', 'NotAlphaBlendValueFocused', FNotAlphaBlendValueFocused);

  finally
    Ini.Free;
  end;
end;

procedure TMainForm.LoadSettings;
var
  Ini: TIniFile;
  SettingsPath: string;
  W, H: Integer;
  B: Boolean;
begin
  Ini := TIniFile.Create(FPath + 'settings.ini');
  try
    // Загружаем с дефолтными значениями, если файла ещё нет
    Left := Ini.ReadInteger('Window', 'Left', 100);
    Top := Ini.ReadInteger('Window', 'Top', 100);
    W := Ini.ReadInteger('Window', 'Width', 800);
    H := Ini.ReadInteger('Window', 'Height', 600);
    FAlphaBlendValue := Ini.ReadInteger('Window', 'AlphaBlendValue', 255);
    B := Ini.ReadBool('Window', 'FormStyle', False);

    FNotAlphaBlendValueFocused := Ini.ReadBool('Window', 'NotAlphaBlendValueFocused', False);

    MainForm.AlphaBlendValue := FAlphaBlendValue;

    miTrayIconFormStyle.Checked := B;
    if B then
       MainForm.FormStyle := fsSystemStayOnTop
   else MainForm.FormStyle := fsNormal;

    // Важно: не ставить слишком маленькие размеры, чтобы окно не исчезло с экрана
    if W < 2 then W := 200;
    if H < 2 then H := 200;

    MainForm.Width := W;
    MainForm.Height := H;
    MainForm.Left := Left;
    MainForm.Top := Top;

    // Восстанавливаем состояние окна, если нужно
    WindowState := TWindowState(Ini.ReadInteger('Window', 'State', 0));
  finally
    Ini.Free;
  end;
end;

procedure TMainForm.SetAlphaBlendValue(AValue: Integer);
begin
  if FAlphaBlendValue = AValue then Exit;
  FAlphaBlendValue := AValue;
  MainForm.AlphaBlendValue := FAlphaBlendValue;
end;

{
procedure TMainForm.UpdateTrayIconWithNumber(AIcon: TTrayIcon; Value: Integer);
var
  Bmp: TBitmap;
  S: string;
  W, H: Integer;
begin
  if not Assigned(AIcon) then Exit;

  Bmp := TBitmap.Create;
  try
    // Фиксируем размер — это критично для стабильности
    Bmp.SetSize(32, 32);
    Bmp.PixelFormat := pf32bit;

    {
    // Загружаем свой логотип (лучше .bmp или .ico; .png без доп. библиотек может не сработать)
    if FileExists('Notes.ico') then
      Bmp.LoadFromFile('Notes.ico')
    else
    begin
      // Если файла нет — рисуем простой цветной круг как запасной фон
      Bmp.Canvas.Brush.Color := clNavy;
      Bmp.Canvas.Pen.Color   := clNavy;
      Bmp.Canvas.Ellipse(2, 2, 30, 30);
    end;
    }
    Bmp.Assign(AIcon.Icon);

    // Отключаем прозрачность — так фон точно будет виден
    Bmp.Transparent := True;
    Bmp.TransparentColor := clNone;

    // Рисуем цифры поверх логотипа
    Bmp.Canvas.Font.Name := 'Arial';
    Bmp.Canvas.Font.Size := 12;          // оптимально для 32px
    Bmp.Canvas.Font.Style := [fsBold];
    Bmp.Canvas.Font.Color := clWhite;    // белый цвет — максимальный контраст

    S := IntToStr(Value);
    W := Bmp.Canvas.TextWidth(S);
    H := Bmp.Canvas.TextHeight(S);

    if (W = 0) or (H = 0) then
      Bmp.Canvas.TextOut(14, 14, '?')
    else
      Bmp.Canvas.TextOut((Bmp.Width - W) div 2, (Bmp.Height - H) div 2, S);

    AIcon.Icon.Assign(Bmp);
  finally
    Bmp.Free;
  end;
end;
}

function TMainForm.MeasureTextHeight(const TextStr: string; ACanvas: TCanvas;
  MaxWidth: Integer): Integer;
var
  Words: TStringList;
  i, CurWidth, LineCount: Integer;
  WordWidth: Integer;
  FontHeight: Integer;
begin
  FontHeight := ACanvas.TextHeight('Ag'); // примерная высота строки
  if FontHeight = 0 then FontHeight := 16;

  Words := TStringList.Create;
  try
    Words.Delimiter := ' ';
    Words.StrictDelimiter := True;
    Words.DelimitedText := TextStr;

    CurWidth := 0;
    LineCount := 1;

    for i := 0 to Words.Count - 1 do
    begin
      if Words[i] = '' then Continue;

      WordWidth := ACanvas.TextWidth(Words[i]);
      if CurWidth + WordWidth <= MaxWidth then
        CurWidth := CurWidth + WordWidth + ACanvas.TextWidth(' ') // пробел между словами
      else
      begin
        // Слово не влезает — переносим на новую строку
        Inc(LineCount);
        CurWidth := WordWidth;
      end;
    end;
  finally
    Words.Free;
  end;

  Result := LineCount * FontHeight + TOP_MARGIN; // +4 — небольшой вертикальный отступ
end;

end.

