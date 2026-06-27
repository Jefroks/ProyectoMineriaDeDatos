unit Unit5;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Grids, StdCtrls;

type

  { TDIANA }

  TMatriz = array of array of double;

  TDIANA = class(TForm)
    CalcDist: TButton;
    MatrizDistancias: TStringGrid;
    procedure CalcDistClick(Sender: TObject);
  private

  public

  end;

var
  DIANA: TDIANA;
  MtzDist: TMatriz;

implementation

{$R *.lfm}

{ TDIANA }

uses unit1;

procedure distEucl();
var
  x, y1, y2: integer;
  suma: double;
begin
  SetLength(MtzDist, Length(Mtz[0]), Length(Mtz[0]));

  for x := 0 to High(Mtz) do
  begin
    if Mtz[x, 0] = 0 then
    begin
      suma := suma + Sqr(Mtz[x, y1] - Mtz[x, y2]);
      for y1 := 1 to High(Mtz[0]) do
      begin
        for y2 := y1 to High(Mtz[0]) do
        begin
          MtzDist[y1, y2] := sqrt(suma);
          MtzDist[y2, y1] := MtzDist[y1, y2];
          suma := 0;
        end;
      end;
    end;
  end;


  {for y1 := 0 to High(Mtz[0]) do
  begin
    for y2 := y1 to High(Mtz[0]) do
    begin
      suma := 0;

      for x := 0 to High(Mtz) - 1 do
      begin
        if Mtz[x, 0] = 0 then
        begin
          suma := suma + Sqr(Mtz[x, y1] - Mtz[x, y2]);
        end;
      end;

      MtzDist[y1, y2] := sqrt(suma);
      MtzDist[y2, y1] := MtzDist[y1, y2];
    end;
  end; }
end;

procedure TDIANA.CalcDistClick(Sender: TObject);
var
  x, y: integer;
begin
  distEucl();

  MatrizDistancias.ColCount := Length(MtzDist);
  MatrizDistancias.RowCount := Length(MtzDist[0]);

  for x := 0 to High(MtzDist) do
  begin
    for y := 0 to High(MtzDist[0]) do
    begin
      MatrizDistancias.Cells[x, y] := FloatToStr(MtzDist[x, y]);
    end;
  end;
end;

end.
