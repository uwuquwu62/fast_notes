unit uSettings;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls, StdCtrls,
  Buttons;

type

  { TSettingsForm }

  TSettingsForm = class(TForm)
    cbAlphaBalandFocused: TCheckBox;
    ColorDialog1: TColorDialog;
    FontDialog1: TFontDialog;
    Label1: TLabel;
    SpeedButton1: TSpeedButton;
    SpeedButton2: TSpeedButton;
    TrackBar: TTrackBar;
    procedure cbAlphaBalandFocusedClick(Sender: TObject);
    procedure SpeedButton1Click(Sender: TObject);
    procedure SpeedButton2Click(Sender: TObject);
    procedure TrackBarChange(Sender: TObject);
  private

  public

  end;

var
  SettingsForm: TSettingsForm;

implementation

uses uMainForm;

{$R *.lfm}

{ TSettingsForm }

procedure TSettingsForm.TrackBarChange(Sender: TObject);
begin
  MainForm.ABValue := TrackBar.Position;
end;

procedure TSettingsForm.cbAlphaBalandFocusedClick(Sender: TObject);
begin
  MainForm.NotABValueFocused := cbAlphaBalandFocused.Checked;
end;

procedure TSettingsForm.SpeedButton1Click(Sender: TObject);
begin
  if ColorDialog1.Execute then
  begin
    MainForm.Color := ColorDialog1.Color;
    MainForm.CheckListBox.Color := ColorDialog1.Color;
  end;
end;

procedure TSettingsForm.SpeedButton2Click(Sender: TObject);
begin
  if FontDialog1.Execute then
  begin
    MainForm.Font := FontDialog1.Font;
    MainForm.CheckListBox.Font := FontDialog1.Font;
    MainForm.Repaint;
  end;
end;

end.

