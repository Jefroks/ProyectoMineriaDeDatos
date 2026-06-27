unit Unit2;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus, ExtCtrls,
  StdCtrls, Grids, TAGraph, TASeries, Types;

type

  { TDatosSint }
  TMatriz = array of array of double;

  TDatosSint = class(TForm)
    Clear: TButton;
    GSintData: TButton;
    Label1: TLabel;
    Label2: TLabel;
    Matriz: TStringGrid;
    Archivo: TMenuItem;
    GsintMtz: TMenuItem;
    DIANAMenu: TMenuItem;
    SelectColor: TColorButton;
    ColorDialog: TColorDialog;
    lienzo: TImage;
    PrepoMenu: TMenuItem;
    MainMenu: TMainMenu;
    naiveBayesMenu: TMenuItem;
    vetanas: TMenuItem;
    procedure clearClick(Sender: TObject);
    procedure DIANAMenuClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GSintDataClick(Sender: TObject);
    procedure GsintMtzClick(Sender: TObject);
    procedure lienzoMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure naiveBayesMenuClick(Sender: TObject);
    procedure PrepoMenuClick(Sender: TObject);
  private

  public

  end;

var
  DatosSint: TDatosSint;
  Contador: integer;
  SintMtz: TMatriz;
  ClasesNumericas: array of double;
  clasesColor, ColoresAux: array of Tcolor;

implementation

{$R *.lfm}

{ TDatosSint }
uses unit1, unit3, unit5;

procedure TDatosSint.FormCreate(Sender: TObject);
begin
  DatosSint.WindowState := wsMaximized;
end;

procedure TDatosSint.FormShow(Sender: TObject); //inicializacion del lienzo
begin
  lienzo.Canvas.Rectangle(0, 0, lienzo.Width, lienzo.Height);
  contador := 0;
end;

procedure TDatosSint.clearClick(Sender: TObject);
//limpieza del lienzo y variables relacionadas
begin
  lienzo.Canvas.Brush.Color := clWhite;
  lienzo.Canvas.FillRect(0, 0, lienzo.Width, lienzo.Height);
  contador := 0;

  SetLength(SintMtz, 0);
  SetLength(clasesColor, 0);
  SetLength(ClasesNumericas, 0);
  SetLength(ColoresAux, 0);

  Matriz.ColCount := 1;
  Matriz.RowCount := 1;
  Matriz.Cells[0, 0] := '';
end;

procedure ObtenerClaseNum(color: Tcolor);
var
  i, indice: integer;
  ClaseRep: boolean;
begin
  ClaseRep := False;
  indice := -1;
  // Buscar si el color ya existe
  for i := 0 to High(ColoresAux) do
  begin
    if ColoresAux[i] = color then
    begin
      ClaseRep := True;
      indice := i;
      Break;
    end;
  end;

  // Si no existe, agregarlo
  if not ClaseRep then
  begin
    SetLength(ColoresAux, Length(ColoresAux) + 1);
    ColoresAux[High(ColoresAux)] := color;
    indice := High(ColoresAux);
  end;

  ClasesNumericas[Contador - 1] := indice;
end;

procedure TDatosSint.lienzoMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if Button = mbLeft then
  begin
    //Dibujo del punto sobre el lienzo
    lienzo.Canvas.Brush.Color := SelectColor.ButtonColor;
    lienzo.Canvas.Ellipse(X, Y, X + 8, Y + 8);

    Inc(Contador);
    SetLength(SintMtz, 3, Contador + 1);
    SetLength(clasesColor, Contador);
    SetLength(ClasesNumericas, Contador);

    SintMtz[0, Contador] := X;    //atributo 1
    SintMtz[1, Contador] := Y;    //atributo 2
    clasesColor[Contador - 1] := SelectColor.ButtonColor; //arreglo de clases de color
    ObtenerClaseNum(SelectColor.ButtonColor);
    //funcion para transformar clases de color a un valor numerico
    SintMtz[2, Contador] := ClasesNumericas[Contador - 1];

    //encabezados
    SintMtz[0, 0] := 0;
    SintMtz[1, 0] := 0;
    SintMtz[2, 0] := Length(ColoresAux);
  end;
end;

procedure TDatosSint.GSintDataClick(Sender: TObject);
var
  x, y: integer;
begin
  if (Length(SintMtz) = 0) or (Length(SintMtz[0]) = 0) then
  begin
    ShowMessage('Es necesario dibujar los datos en el lienzo');
    Exit;
  end;

  Matriz.ColCount := Length(SintMtz);
  Matriz.RowCount := Length(SintMtz[0]);

  for x := 0 to High(SintMtz) do
  begin
    for y := 0 to High(SintMtz[0]) do
    begin
      Matriz.Cells[x, y] := floatToStr(SintMtz[x, y]);
    end;
  end;
end;

//nav bar
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TDatosSint.GsintMtzClick(Sender: TObject);
begin
  if (Length(SintMtz) = 0) or (Length(SintMtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  PreP.save(SintMtz);
  ShowMessage('Matriz sintetica guardada');
end;

procedure TDatosSint.naiveBayesMenuClick(Sender: TObject);
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;
  DatosSint.hide;
  naiveBayes.Show;
end;

procedure TDatosSint.PrepoMenuClick(Sender: TObject);
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;
  DatosSint.hide;
  Prep.Show;
end;

procedure TDatosSint.DIANAMenuClick(Sender: TObject);
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;
  DatosSint.hide;
  DIANA.Show;
end;

end.
