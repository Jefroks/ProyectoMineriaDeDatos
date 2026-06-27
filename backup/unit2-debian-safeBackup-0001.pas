unit Unit2;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus, ExtCtrls,
  TAGraph, TASeries, Types;

type

  { TDatosSint }


  TDatosSint = class(TForm)
    Chart1: TChart;
    sinthData: TUserDrawnSeries;
    Prepo: TMenuItem;
    MainMenu: TMainMenu;
    naiveBayes: TMenuItem;
    vetanas: TMenuItem;
    procedure naiveBayesClick(Sender: TObject);
    procedure PrepoClick(Sender: TObject);
    procedure sinthDataDraw(ACanvas: TCanvas; const ARect: TRect);
  private

  public

  end;

var
  DatosSint: TDatosSint;

implementation

{$R *.lfm}

{ TDatosSint }
uses unit1;

//apertura de ventanas
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TDatosSint.naiveBayesClick(Sender: TObject);
begin

end;

procedure TDatosSint.PrepoClick(Sender: TObject);
begin
  Prep.show;
  DatosSint.hide;
end;

procedure TDatosSint.sinthDataDraw(ACanvas: TCanvas; const ARect: TRect);
begin

end;


end.

