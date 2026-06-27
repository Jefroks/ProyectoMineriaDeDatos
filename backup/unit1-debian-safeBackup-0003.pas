unit unit1;

//High(Mtz) retorna el tamaño -1 de la primera dimension de la matriz (columnas)
//High(mtz[x]) retorno el tamaño - 1 de la segunda dimension de la matriz (filas)

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus, Grids, StdCtrls,
  ComCtrls, TAGraph, TASeries, TAMultiSeries, Math;

type

  { TPreP }
  TMatriz = array of array of double;

  TPreP = class(TForm)
    colA: TComboBox;
    colB: TComboBox;
    GrafBoxPlot: TButton;
    GrafDisp: TButton;
    GrafBarras: TButton;
    Grafica: TChart;
    DIANAmenu: TMenuItem;
    naiveBayesMenu: TMenuItem;
    goToForm2: TButton;
    Archivo: TMenuItem;
    DisplayMMM: TMemo;
    GraficaBarras: TBarSeries;
    GraficaBoxPlot: TBoxAndWhiskerSeries;
    GraficaDisp: TLineSeries;
    MedDesv: TButton;
    EDecimal: TButton;
    GmtzED: TMenuItem;
    GmtzMM: TMenuItem;
    GmtzZs: TMenuItem;
    MainMenu: TMainMenu;
    abrir: TOpenDialog;
    guardar: TSaveDialog;
    Gcalcs: TMenuItem;
    DatosSinteticosMenu: TMenuItem;
    openM: TMenuItem;
    displayGraficas: TStringGrid;
    vetanas: TMenuItem;
    Zscore: TButton;
    MinMax: TButton;
    Matriz: TStringGrid;
    min: TTrackBar;
    max: TTrackBar;
    displayM: TStringGrid;
    procedure DatosSinteticosMenuClick(Sender: TObject);
    procedure DIANAmenuClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure GcalcsClick(Sender: TObject);
    procedure GrafBarrasClick(Sender: TObject);
    procedure GrafBoxPlotClick(Sender: TObject);
    procedure GrafDispClick(Sender: TObject);
    procedure MedDesvClick(Sender: TObject);
    procedure EDecimalClick(Sender: TObject);
    procedure GmtzEDClick(Sender: TObject);
    procedure GmtzZsClick(Sender: TObject);
    procedure GmtzMMClick(Sender: TObject);
    procedure MinMaxClick(Sender: TObject);
    procedure openMClick(Sender: TObject);
    procedure ZscoreClick(Sender: TObject);
    procedure naiveBayesMenuClick(Sender: TObject);
    procedure contadorFrecuencias();
    procedure save(SM: Tmatriz);
  private

  public

  end;

var
  //todas las variables y arreglos utilizados son globales
  PreP: TPreP;
  F: Textfile;
  Mtz: TMatriz;
  MtzMinMax: TMatriz;
  MtzZs: TMatriz;
  MtzEDec: TMatriz;
  MtzOrd: Tmatriz;
  media, desvStd, mediana, clases, clasesAux, freq, Vmins, Vmaxs, Q1, Q3: array of
  double;
  Vmin, Vmax: double;

implementation

{$R *.lfm}

{ TPreP }
uses unit2, unit3, unit5;

procedure TPreP.FormCreate(Sender: TObject);
begin
  WindowState := wsMaximized;
end;

procedure TPreP.openMClick(Sender: TObject);
var
  x, y: integer;
  alto, ancho: integer;
  Partes: array of string;
  Linea: string;
begin
  //icializacion del tamaño de la matriz
  alto := 0;
  ancho := 0;

  if abrir.Execute then
  begin
    AssignFile(f, abrir.FileName);

    {$I-}
    Reset(F);
    {$I+}

    //definicion del tamaño de la matriz a abrir
    while not EOF(f) do
    begin
      ReadLn(f, Linea);  //lee el contenido del archivo y lo almacena en un string
      Inc(alto);        //aumentamos el contador de filas en uno
      begin
        ancho := 1;     //inicializamos las columnas
        for x := 1 to Length(Linea) do  //recorremos toda la fila para buscar comas
        begin
          if Linea[x] = ',' then
            Inc(ancho);         //si encuentra una coma aumenta el numero de columnas
        end;
      end;
    end;

    CloseFile(f);

    SetLength(Mtz, ancho, alto);   //definicion del tamaño de la matriz
    SetLength(partes, ancho);
    //arreglo para almacenar linea por linea el contenido de la matriz

    matriz.ColCount := ancho;       //asignamos el tamaño de la matriz al string grid
    matriz.RowCount := alto;

    Reset(f);

    x := 0;    //reiniciamos la variable
    y := 0;

    while not EOF(f) do
    begin
      ReadLn(f, Linea);            //volvemos a leer el archivo
      Partes := Linea.Split([',']);
      //dividimos la fila cada que aparezca una coma (split guarda el contenido de un string en un array)

      for x := 0 to ancho - 1 do      //por cada columna
      begin
        Mtz[x, y] := StrToFloat(Partes[x]);
        //asignamos el contenido del arreglo con el contenido del txt a la matriz
        matriz.Cells[x, y] := FloatToStr(Mtz[x, y]); //mostramos la matriz en el string
      end;

      Inc(y);

    end;
    CloseFile(f);


    contadorFrecuencias();
  end;
  colA.Items.Clear;
  colB.Items.Clear;
  //llenado de comboxes
  for x := 0 to High(Mtz) - 1 do
  begin
    colA.Items.Add('columna: ' + IntToStr(x + 1));
    colB.Items.Add('columna: ' + IntToStr(x + 1));
  end;
end;

procedure QuickSort(var A: array of double; L, R: integer);
var
  i, j: integer;
  pivote, temp: double;
begin
  i := L;
  j := R;
  pivote := A[(L + R) div 2];

  repeat
    while A[i] < pivote do Inc(i);
    while A[j] > pivote do Dec(j);

    if i <= j then
    begin
      temp := A[i];
      A[i] := A[j];
      A[j] := temp;
      Inc(i);
      Dec(j);
    end;
  until i > j;

  if L < j then QuickSort(A, L, j);
  if i < R then QuickSort(A, i, R);
end;

procedure SortColumnas();
var
  x, y: integer;
  tempCol: array of double;
begin
  SetLength(MtzOrd, Length(Mtz), Length(Mtz[0]));
  SetLength(tempCol, High(Mtz[0]));

  // ordenar todas las columnas
  for x := 0 to High(Mtz) - 1 do
  begin
    for y := 1 to High(Mtz[0]) do
      tempCol[y - 1] := Mtz[x, y];

    QuickSort(tempCol, 0, High(Mtz[0]) - 1);

    for y := 1 to High(Mtz[0]) do
    begin
      MtzOrd[x, y] := tempCol[y - 1];
      //ignora la primera fila
      MtzOrd[x, 0] := Mtz[x, 0];

    end;
    for y := 0 to High(Mtz[0]) do
    begin
      //ignora la ultima columna
      MtzOrd[High(Mtz), y] := Mtz[High(Mtz), y];
    end;
  end;

end;

procedure calcMediana();
var
  x, n: integer;
begin
  n := High(Mtz);
  SetLength(mediana, n);

  for x := 0 to High(Mtz) - 1 do
    if n mod 2 <> 0 then
      mediana[x] := MtzOrd[x, (n div 2) + 1]
    //calculo del valor medio si el tamaño de la columna es impar
    else
      mediana[x] := (MtzOrd[x, (n div 2)] + MtzOrd[x, (n div 2) + 1]) / 2;
  //calculo del valor medio si es el tamaño de la columna es par
end;

procedure cuartiles();  //funcion de calculo de los cuartiles 1 y 3 por columna
var
  x, n: integer;
  PosQ1, PosQ3: double;
begin
  SetLength(Q1, High(Mtz));
  SetLength(Q3, High(Mtz));

  n := Length(Mtz[0]);

  for x := 0 to High(Mtz) - 1 do
  begin
    PosQ1 := ((n + 1) / 4);               //obtencion de la posicion del cuartil
    Q1[x] := MtzOrd[x, round(PosQ1)]; //obtencion del cuartil en base a la posicion

    PosQ3 := ((3 * (n + 1)) / 4);
    Q3[x] := MtzOrd[x, round(PosQ3)];
  end;
end;

//calculo de los valores maximos y minimos de una columna
procedure calcMinMaxM(columna: integer);
var
  y: integer;
begin
  SetLength(Vmins, High(Mtz));
  SetLength(Vmaxs, High(Mtz));
  //asignamos el valor incial de cada columna de la matriz a las variables auxiliares para poder compararlas
  Vmin := Mtz[columna, 1];
  Vmax := Mtz[columna, 1];

  for y := 1 to High(Mtz[0]) do
  begin
    if Mtz[columna, y] < Vmin then //buscamos si hay un valor menor
      Vmin := Mtz[columna, y];
    if Mtz[columna, y] > Vmax then //buscamos si hay un valor menor
      Vmax := Mtz[columna, y];
  end;

  Vmins[columna] := Vmin;
  Vmaxs[columna] := Vmax;
end;

procedure CalcDesvStd();
var
  x, y, n: integer;
  suma, cuadrados: double;
begin
  SetLength(media, High(Mtz));
  //definimos el tamaño de los arreglos donde almacenaremos los calculos
  SetLength(desvStd, High(Mtz));
  n := High(Mtz);
  for x := 0 to High(Mtz) - 1 do //columnas
  begin
    suma := 0;
    for y := 1 to High(Mtz[0]) do //primer for para calcula la suma total por columna
    begin
      suma := suma + Mtz[x, y];
    end;
    media[x] := suma / n; //Calcula de la media por columna y la almacena en un arreglo
    cuadrados := 0;
    for y := 1 to High(Mtz[0]) do
      //segundo for para calcular la suma de los terminos cuadraticos por columna
    begin
      cuadrados := cuadrados + Sqr(Mtz[x, y] - media[x]);
    end;
    desvStd[x] := Sqrt(cuadrados / n);
    //calcula la desviacion y la almacena en un arreglo
    if desvStd[x] = 0 then
    begin
      desvStd[x] := 1E-6;
    end;
  end;
end;

procedure TPreP.contadorFrecuencias();
var
  y, i, j, k, contador: integer;
  ClaseRep: boolean;
begin
  setLength(clases, High(Mtz[0]));

  for y := 1 to High(Mtz[0]) do  //recorre la ultima columna excluyendo el primer dato
  begin
    clases[y - 1] := Mtz[High(Mtz), y];
    //almacena las clases en un arreglo sin encabezado
  end;

  SetLength(clasesAux, 0); //definimos arreglos vacios
  SetLength(freq, 0);

  for i := 0 to High(clases) do
  begin
    ClaseRep := False;
    // verificar si ya está en clasesUnicas
    for k := 0 to High(clasesAux) do
    begin
      if clases[i] = clasesAux[k] then
      begin
        ClaseRep := True;
        Break;
      end;
    end;
    // si no existe, lo agregamos
    if not ClaseRep then
    begin
      // agregar nueva clase
      SetLength(clasesAux, Length(clasesAux) + 1);
      //ampliamos el tamaño del arreglo tantas veces como clases haya
      clasesAux[High(clasesAux)] := clases[i];
      //colocamos en la ultima posicion de arreglo de clases

      // contar frecuencia
      contador := 0;
      for j := 0 to High(clases) do
      begin
        if clases[i] = clases[j] then
          Inc(contador);
      end;

      //ordenamos el arreglo de clase para su correcta impresion
      QuickSort(clasesAux, 0, High(clasesAux));

      // guardar frecuencia
      SetLength(freq, Length(freq) + 1);
      //high retorna length-1 del arreglo
      freq[High(freq)] := contador;
    end;
  end;
end;

//preprosesamiento
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TPreP.MinMaxClick(Sender: TObject);
var
  x, y: integer;
  Valor: double;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  if max.Position <= min.Position then
  begin
    ShowMessage('Ingrese valores minimos y/o maximos validos');
    Exit;
  end;

  displayM.ColCount := Length(Mtz);
  displayM.RowCount := Length(Mtz[0]);

  SetLength(MtzMinMax, Length(Mtz), Length(Mtz[0]));

  for x := 0 to High(Mtz) - 1 do
  begin
    calcMinMaxM(x);
    //obtencion de los valores maximos y minimos de cada columna
    for y := 1 to High(Mtz[0]) do
    begin
      Valor := (Mtz[x, y] - Vmin) / (Vmax - Vmin) * (max.Position - min.Position) +
        min.Position; //calculamos el min max en base a los limites puestos en el scroll
      MtzMinMax[x, y] := Valor;
      displayM.Cells[x, 0] := floatToStr(MtzMinMax[x, 0]);
    end;
  end;

  for x := 0 to High(MtzMinMax) do
  begin
    for y := 0 to High(MtzMinMax[0]) do
    begin
      //ignora la ultima columna
      MtzMinMax[High(Mtz), y] := Mtz[High(Mtz), y];
      //ignora la primera fila
      MtzMinMax[x, 0] := Mtz[x, 0];
    end;
  end;

  for x := 0 to High(MtzMinMax) do
  begin
    for y := 0 to High(MtzMinMax[0]) do
    begin
      displayM.Cells[x, y] := floatToStr(MtzMinMax[x, y]);
    end;
  end;

end;

procedure TPreP.ZscoreClick(Sender: TObject);
var
  Zsc: double;
  x, y: integer;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  displayM.ColCount := Length(Mtz);
  displayM.RowCount := Length(Mtz[0]);

  SetLength(MtzZs, Length(Mtz), Length(Mtz[0]));

  CalcDesvStd();
  for x := 0 to High(Mtz) do
  begin
    for y := 0 to High(Mtz[0]) do
    begin
      if desvStd[x] <> 0 then
        Zsc := (Mtz[x, y] - media[x]) / desvStd[x]
      else
        Zsc := 0;

      MtzZs[x, y] := Zsc;
      //ignora la primera fila
      MtzZs[x, 0] := Mtz[x, 0];
      //ignora la ultima columna
      MtzZs[High(Mtz), y] := Mtz[High(Mtz), y];
      displayM.Cells[x, y] := FloatToStr(MtzZs[x, y]);
    end;
  end;
end;

procedure TPreP.EDecimalClick(Sender: TObject);
var
  ED, maxAbs, v: double;
  x, y, j: integer;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  displayM.ColCount := Length(Mtz);
  displayM.RowCount := Length(Mtz[0]);

  SetLength(MtzEdec, Length(Mtz), Length(Mtz[0]));

  //busca el valor absoluto mayor de la matriz ignorando la primera fila y la ultima columna
  maxAbs := 0;
  for x := 0 to High(Mtz) - 1 do
  begin
    for y := 1 to High(Mtz[0]) do
    begin
      v := Abs(Mtz[x, y]);
      if v > maxAbs then
        maxAbs := v;
    end;
  end;

  //buscamos un j tal que el valor absoluto mas grande de la matriz dividido entre 10 sea menor o igual a 1
  j := 0;
  while maxAbs >= 1 do
  begin
    maxAbs := maxAbs / 10;
    Inc(j);
    //j representa el numero de veces que se tiene que dividir los valores de la matriz para obtener la escala decimal
  end;

  for x := 0 to High(Mtz) do
  begin
    for y := 0 to High(Mtz[0]) do
    begin
      ED := Mtz[x, y] / Power(10, j);
      MtzEdec[x, y] := ED;
      //ignora la primera fila
      MtzEDec[x, 0] := Mtz[x, 0];
      //ignora la ultima columna
      MtzEDec[High(Mtz), y] := Mtz[High(Mtz), y];
      displayM.Cells[x, y] := FloatToStr(MtzEdec[x, y]);
    end;
  end;
end;

procedure TPreP.MedDesvClick(Sender: TObject); // boton mostrar media y desviacion std
var
  x, y: integer;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  displayM.ColCount := Length(Mtz);
  displayM.RowCount := Length(Mtz[0]);
  SortColumnas();
  calcMediana();
  CalcDesvStd();
  displayMMM.Clear;

  for x := 0 to High(Mtz) do
    for y := 0 to High(Mtz[0]) do
      displayM.Cells[x, y] := floatToStr(MtzOrd[x, y]);

  for x := 0 to High(Mtz) - 1 do
  begin
    displayMMM.Lines.Add(Format(
      'Columna %d: Media: %.2f, Desv Estd: %.2f, Mediana: %.2f',
      [x + 1, media[x], desvStd[x], mediana[x]]));
  end;
end;

//Visualizacion
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TPreP.GrafBarrasClick(Sender: TObject);
var
  y: integer;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  displayGraficas.ColCount := 2;
  displayGraficas.RowCount := Length(clasesAux);

  for y := 0 to High(clasesAux) do
  begin
    displayGraficas.Cells[0, y] := FloatToStr(clasesAux[y]);
    displayGraficas.Cells[1, y] := FloatToStr(freq[y]);
  end;

  GraficaBarras.Clear;
  GraficaDisp.Clear;
  GraficaBoxPlot.Clear;

  for y := 0 to High(clasesAux) do
  begin
    GraficaBarras.AddXY(clasesAux[y], freq[y]);
  end;

end;

procedure TPreP.GrafDispClick(Sender: TObject);
var
  y: integer;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  if (colA.ItemIndex = -1) or (colB.ItemIndex = -1) then
  begin
    ShowMessage('Es necesario seleccionar columnas a mostrar');
    Exit;
  end;

  displayGraficas.ColCount := 2;
  displayGraficas.RowCount := High(mtz[0]);

  for y := 1 to High(mtz[0]) do
  begin
    displayGraficas.Cells[0, y - 1] := FloatToStr(mtz[colA.ItemIndex, y]);
    displayGraficas.Cells[1, y - 1] := FloatToStr(mtz[colB.ItemIndex, y]);
  end;

  GraficaDisp.Clear;
  GraficaBarras.Clear;
  GraficaBoxPlot.Clear;

  for y := 1 to High(mtz[0]) do
  begin
    GraficaDisp.AddXY(mtz[colA.ItemIndex, y], mtz[colB.ItemIndex, y]);
  end;
end;

procedure TPreP.GrafBoxPlotClick(Sender: TObject);
var
  x: integer;
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;

  displayGraficas.ColCount := High(Mtz);
  displayGraficas.RowCount := 5;

  SortColumnas();
  calcMediana();
  cuartiles();
  for x := 0 to High(Mtz) - 1 do
  begin
    calcMinMaxM(x);
    displayGraficas.Cells[x, 0] := FloatToStr(Vmins[x]);
    displayGraficas.Cells[x, 1] := FloatToStr(Vmaxs[x]);
    displayGraficas.Cells[x, 2] := FloatToStr(mediana[x]);
    displayGraficas.Cells[x, 3] := FloatToStr(Q1[x]);
    displayGraficas.Cells[x, 4] := FloatToStr(Q3[x]);
  end;

  GraficaDisp.Clear;
  GraficaBarras.Clear;
  GraficaBoxPlot.Clear;

  for x := 0 to High(Mtz) - 1 do
  begin
    GraficaBoxPlot.AddXY(x, Vmins[x], Q1[x], mediana[x], Q3[x], Vmaxs[x]);
  end;

end;

//Guardado
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TPreP.save(SM: Tmatriz); //funcion de guardar matriz en un txt
var
  x, y: integer;
begin
  if guardar.Execute then
  begin
    AssignFile(f, guardar.FileName);
    Rewrite(f);
    for y := 0 to High(SM[0]) do
    begin
      for x := 0 to High(SM) do
      begin
        Write(f, floatToStr(SM[x, y]));
        if x < High(SM) then
          Write(f, ',');
      end;
      writeln(f);
    end;
    CloseFile(f);
  end;
end;

procedure TPreP.GcalcsClick(Sender: TObject);
var
  x: integer;
begin
  if (Length(media) = 0) or (Length(desvStd) = 0) or (Length(Mtz) = 0) or
    (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario obtener los calculos y/o abrir una matriz');
    Exit;
  end;

  if guardar.Execute then
  begin
    AssignFile(f, guardar.FileName);
    Rewrite(f);
    Writeln(f, '--Calculos--');
    Writeln(f);

    for x := 0 to High(Mtz) do
    begin
      Writeln(f,
        Format('Columna %d: Media: %.2f, Desv Estd: %.2f',
        [x + 1, media[x], desvStd[x]]));
    end;
    CloseFile(f);
  end;

  ShowMessage('Calculos guardados');
end;

procedure TPreP.GmtzMMClick(Sender: TObject);
begin
  if (Length(MtzMinMax) = 0) or (Length(MtzMinMax[0]) = 0) then
  begin
    ShowMessage('Es necesario calcular la matriz');
    Exit;
  end;

  save(MtzMinMax);
  ShowMessage('Matriz MinMax guardada');
end;

procedure TPreP.GmtzZsClick(Sender: TObject);
begin
  if (Length(MtzZs) = 0) or (Length(MtzZs[0]) = 0) then
  begin
    ShowMessage('Es necesario calcular la matriz');
    Exit;
  end;

  save(MtzZs);
  ShowMessage('Matriz Z-Score guardada');
end;

procedure TPreP.GmtzEDClick(Sender: TObject);
begin
  if (Length(MtzEdec) = 0) or (Length(MtzEdec[0]) = 0) then
  begin
    ShowMessage('Es necesario calcular la matriz');
    Exit;
  end;

  save(MtzEdec);
  ShowMessage('Matriz decimal guardada');
end;

//apertura de ventanas
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TPreP.naiveBayesMenuClick(Sender: TObject);
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;
  Prep.hide;
  naiveBayes.Show;
end;

procedure TPreP.DatosSinteticosMenuClick(Sender: TObject);
begin
  Prep.hide;
  DatosSint.Show;
end;

procedure TPreP.DIANAmenuClick(Sender: TObject);
begin
  if (Length(Mtz) = 0) or (Length(Mtz[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz valida');
    Exit;
  end;
  Prep.hide;
  DIANA.Show;
end;

end.
