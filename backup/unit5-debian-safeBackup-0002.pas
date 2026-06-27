unit Unit5;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Grids, StdCtrls, Menus,
  Spin, TAGraph, TASeries;

type

  { TDIANA }

  TMatriz = array of array of double;
  TIntArray = array of integer;

  TDIANA = class(TForm)
    CalcDIANA: TButton;
    colAD: TComboBox;
    colBD: TComboBox;
    DatosSinteticosMenu: TMenuItem;
    GrafDispDIANA: TButton;
    Grafica: TChart;
    GraficaDisp: TLineSeries;
    KClusters: TSpinEdit;
    LabelKClusters: TLabel;
    LabelMtzDist: TLabel;
    LabelMtzClusters: TLabel;
    MainMenu: TMainMenu;
    MatrizDistancias: TStringGrid;
    MatrizClusters: TStringGrid;
    PrePoMenu: TMenuItem;
    vetanas: TMenuItem;
    procedure CalcDIANAClick(Sender: TObject);
    procedure DatosSinteticosMenuClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure GrafDispDIANAClick(Sender: TObject);
    procedure PrePoMenuClick(Sender: TObject);
  private

  public

  end;

var
  extm1, extm2: integer;
  DIANA: TDIANA;
  MtzDist, MtzNoNominalD: TMatriz;
  clusters: array of TIntArray;
  coloresCluster: array of TColor;

implementation

{$R *.lfm}

{ TDIANA }

uses unit1, unit2, unit3;

procedure TDIANA.FormCreate(Sender: TObject);
begin
  WindowState := wsMaximized;
end;

//crea una matriz de datos
procedure registrosNoNominalesD;
var
  x, y, filas, columnasNN: integer;
begin
  filas := Length(Mtz[0]);
  columnasNN := 0;
  SetLength(MtzNoNominalD, 0, filas);

  for x := 0 to High(Mtz) - 1 do
  begin
    if Mtz[x, 0] = 0 then
    begin
      Inc(columnasNN);
      SetLength(MtzNoNominalD, columnasNN, filas);

      for y := 0 to High(Mtz[0]) do
        MtzNoNominalD[columnasNN - 1, y] := Mtz[x, y];
    end;
  end;
end;

//calculo de distancias entre columnas
procedure distEucl(DM: TMatriz);
var
  x, y1, y2: integer;
  cuadrados: double;
begin
  SetLength(MtzDist, 0, 0);
  SetLength(MtzDist, High(DM[0]), High(DM[0]));

  for y1 := 1 to High(DM[0]) do   //recorremos una primera columna
  begin
    for y2 := y1 to High(DM[0]) do  //recorremos una segunda columna
    begin
      cuadrados := 0;

      for x := 0 to High(DM) do  //recorremos los atributos
      begin
        cuadrados := cuadrados + Sqr(DM[x, y1] - DM[x, y2]);
        //calculo de distancias euclidianas
      end;

      //los indices dde la matriz de distancia corresponden a los registros de la matriz original
      MtzDist[y1 - 1, y2 - 1] := Sqrt(cuadrados);
      MtzDist[y2 - 1, y1 - 1] := MtzDist[y1 - 1, y2 - 1]; //simetria de la matriz
    end;
  end;
end;

//guardar en un cluster todas las posiciones de los registros de la matriz original
procedure crearClusterInicial(DM: TMatriz);
var
  y: integer;
begin
  SetLength(clusters, 0, 0);
  SetLength(clusters, 1);
  SetLength(clusters[0], High(DM[0]));

  for y := 1 to High(DM[0]) do
  begin
    clusters[0, y - 1] := y;
  end;
end;

//encuentra el cluster con mas registros en el
function clusterMaxTam: integer;
var
  x: integer;
  tam, maxTam: double;
begin
  maxTam := -1;
  Result := -1;

  //recorremos los clusters
  for x := 0 to High(clusters) do
  begin
    tam := Length(clusters[x]);

    //obtenemos la posicion del cluster con mayor tamaño
    if tam > maxTam then
    begin
      maxTam := tam;
      Result := x;
    end;
  end;
end;

//encuentra los extremos de un cluster dado
procedure calcExtremos(posCluster: integer);
var
  y1, y2: integer;
  regstr1, regstr2: integer;
  maxDist: double;
begin
  maxDist := -1;
  extm1 := -1;
  extm2 := -1;

  for y1 := 0 to High(clusters[posCluster]) do
  begin
    for y2 := y1 + 1 to High(clusters[posCluster]) do
    begin
      regstr1 := clusters[posCluster, y1];
      regstr2 := clusters[posCluster, y2];

      if MtzDist[regstr1, regstr2] > maxDist then
      begin
        maxDist := MtzDist[regstr1, regstr2];
        //obtenemos que registros son los extremos
        extm1 := regstr1;
        extm2 := regstr2;
      end;
    end;
  end;
end;

//parte a la mitad el cluster optimo
procedure dividirCluster(posCluster: integer);
var
  //extm1, extm2: integer;
  y, regstr: integer;
  dist1, dist2: double;
  clusterAux1, clusterAux2: array of integer;
begin
  //obtenemos los extremos del cluster seleccionado
  calcExtremos(posCluster);

  dist1 := -1;
  dist2 := -1;
  SetLength(clusterAux1, 0);
  SetLength(clusterAux2, 0);

  for y := 0 to High(clusters[posCluster]) do
  begin
    //obtenemos una registro almacenado e el cluster
    regstr := clusters[posCluster, y];

    //obtenemos la distancia de ese registro con respecto a los extremos
    dist1 := MtzDist[regstr - 1, extm1 - 1];
    dist2 := MtzDist[regstr - 1, extm2 - 1];

    //asignamos ese elemento a un cluster nuevo en base a su distancia con los extremos
    if dist1 <= dist2 then
    begin
      SetLength(clusterAux1, Length(clusterAux1) + 1);
      clusterAux1[High(clusterAux1)] := regstr;
    end
    else
    begin
      SetLength(clusterAux2, Length(clusterAux2) + 1);
      clusterAux2[High(clusterAux2)] := regstr;
    end;
  end;

  //al cluster actual se le asigna el contenido del cluster nuevo 1
  clusters[posCluster] := clusterAux1;

  //al la siguiente posicion libre de clusters se le asigna el contenido del nuevo cluster 2
  SetLength(clusters, Length(clusters) + 1);
  clusters[High(clusters)] := clusterAux2;
end;

//procedimiento para generar los clusters solicitados
procedure KDIANA(k: integer);
var
  posCluster: integer;
begin
  if k <= 1 then
  begin
    distEucl(MtzNoNominalD);
    crearClusterInicial(MtzNoNominalD);
    Exit;
  end;

  distEucl(MtzNoNominalD);
  crearClusterInicial(MtzNoNominalD);

  while Length(clusters) < k do
  begin
    posCluster := clusterMaxTam;
    dividirCluster(posCluster);
  end;
end;

procedure TDIANA.CalcDIANAClick(Sender: TObject);
var
  x, y, maxFilas, k: integer;
begin
  k := KClusters.Value;
  if k > Length(Mtz[0]) then
  begin
    ShowMessage('ingrese un numero valido de clusters');
    Exit;
  end;

  registrosNoNominalesD;
  KDIANA(k);

  maxFilas := 0;
  for y := 0 to High(Clusters) do
  begin
    if Length(Clusters[y]) > maxFilas then
      maxFilas := Length(Clusters[y]);
  end;

  MatrizDistancias.ColCount := Length(MtzDist);
  MatrizDistancias.RowCount := Length(MtzDist);

  for x := 0 to High(MtzDist) do
  begin
    for y := 0 to High(MtzDist[0]) do
    begin
      MatrizDistancias.Cells[x, y] := floatToStr(MtzDist[x, y]);
    end;
  end;

  MatrizClusters.ColCount := Length(clusters);
  MatrizClusters.RowCount := MaxFilas;

  for x := 0 to High(clusters) do
  begin
    for y := 0 to High(clusters[x]) do
    begin
      MatrizClusters.Cells[x, y] := IntToStr(clusters[x, y]);
    end;
  end;

  colAD.Items.Clear;
  colBD.Items.Clear;
  //llenado de comboxes
  for x := 0 to High(Mtz) - 1 do
  begin
    colAD.Items.Add('columna: ' + IntToStr(x + 1));
    colBD.Items.Add('columna: ' + IntToStr(x + 1));
  end;
end;

//genera un color aleatorio
function RandColor: TColor;
begin
  Result := RGBToColor(Random(200) + 20, Random(200) + 20, Random(200) + 20);
end;

//genera un arreglo de colores aleatorios con tantos colores como clusters haya
procedure ColorsClusters;
var
  i: integer;
begin
  SetLength(coloresCluster, 0);
  SetLength(coloresCluster, Length(clusters));

  Randomize;

  for i := 0 to High(coloresCluster) do
    coloresCluster[i] := RandColor;
end;


//retorna el cluster correspondiente de un registro
function buscarPosCluster(pos: integer): integer;
var
  x, y: integer;
begin
  Result := -1;

  for x := 0 to High(clusters) do
  begin
    for y := 0 to High(clusters[x]) do
    begin
      if clusters[x, y] = pos then
      begin
        Result := x;
        Exit;
      end;
    end;
  end;
end;

//muestra grafica de dispersion de datos de cluster por color
procedure TDIANA.GrafDispDIANAClick(Sender: TObject);
var
  x, y: integer;
  posCluster: integer;
  colorActual: TColor;
begin
  if (Length(Clusters) = 0) or (Length(Clusters[0]) = 0) then
  begin
    ShowMessage('Es necesario generar los clusters');
    Exit;
  end;

  if (colAD.ItemIndex = -1) or (colBD.ItemIndex = -1) then
  begin
    ShowMessage('Es necesario seleccionar columnas a mostrar');
    Exit;
  end;

  ColorsClusters;
  GraficaDisp.Clear;

  for y := 1 to High(MtzNoNominalD[0]) do
  begin
    posCluster := buscarPosCluster(y);

    colorActual := coloresCluster[posCluster];
    //GraficaDisp.Pointer.Brush.Color:=colorActual;

    GraficaDisp.AddXY(MtzNoNominalD[colAD.ItemIndex, y],
      MtzNoNominalD[colBD.ItemIndex, y],
      '', colorActual);
  end;
end;

//elementos del nav menu
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TDIANA.DatosSinteticosMenuClick(Sender: TObject);
begin
  DIANA.hide;
  DatosSint.Show;
end;

procedure TDIANA.PrePoMenuClick(Sender: TObject);
begin
  DIANA.hide;
  PreP.Show;
end;

end.
