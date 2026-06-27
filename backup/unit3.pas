unit Unit3;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Grids, Menus, StdCtrls,
  TAGraph, TASeries;

type

  { TNaiveBayes }
  TMatriz = array of array of double;

  TNaiveBayes = class(TForm)
    abrir: TOpenDialog;
    GraficasNaive: TChart;
    DisplayErrExct: TStringGrid;
    clasfNewExp: TButton;
    displayProbsClass: TStringGrid;
    Archivo: TMenuItem;
    DisplayMtzEntm1: TButton;
    GraficaBarrasProbs: TBarSeries;
    LabelMtzEnt: TLabel;
    LabelMtzProb: TLabel;
    LabelMtzProb1: TLabel;
    LabelMtzTest: TLabel;
    MatrizPrueba: TStringGrid;
    displayMargen: TMemo;
    KfoldMenu: TMenuItem;
    DIANAMenu: TMenuItem;
    openMtzP: TMenuItem;
    MainMenu: TMainMenu;
    MatrizEntrenamiento: TStringGrid;
    PrePoMenu: TMenuItem;
    DatosSinteticosMenu: TMenuItem;
    vetanas: TMenuItem;
    procedure ArchivoClick(Sender: TObject);
    procedure clasfNewExpClick(Sender: TObject);
    procedure DatosSinteticosMenuClick(Sender: TObject);
    procedure DIANAMenuClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure KfoldMenuClick(Sender: TObject);
    procedure MatrizPruebaClick(Sender: TObject);
    procedure openMtzPClick(Sender: TObject);
    procedure PrePoMenuClick(Sender: TObject);
    procedure probClaseApriori;
    procedure registrosNoNominales;
    procedure mediaNoNominal;
    procedure desvStdNoNominal;
    procedure registrosNominales;
    procedure datoUnicoClase;
    procedure crearCuboFrecuenciaNominal;
    procedure crearCuboProbNominal;
    procedure clasificar(y: integer);
    procedure margenDeError;
    procedure displayMts;
    procedure limpiarModelo();
  private

  public

  end;

var
  NaiveBayes: TNaiveBayes;
  FdeDensidad, probPrioriClase, Verosimilitud, ProbPosterior: array of double;
  clasesClasf, clasesMtzPrueba, clasesEntrenamiento: array of double;
  MtzPrueba, MtzNominal, datosAux, MediaAC, DesvStdAC, contadorClase,
  MtzNoNominal, MtzProbPost, MtzEntrenamiento: TMatriz;
  cuboFrecuenciaNominal: array of array of array of integer;
  cuboProbNominal: array of array of array of double;
  contadorClaseTotal: array of integer;

implementation

{$R *.lfm}

{ TNaiveBayes }
uses unit1, unit2, unit4, unit5;

procedure TNaiveBayes.FormCreate(Sender: TObject);
begin
  NaiveBayes.WindowState := wsMaximized;
end;

//calculos no nominales
{-------------------------------------------------------------------------------------------------------------------------------------------}
// crea una submatriz de la matriz de entrenamiento que contiene solo los datos no nominales (incluye clases para comparaciones)
procedure TNaiveBayes.registrosNoNominales;
var
  x, y, filas, columnasNN: integer;
begin
  filas := Length(MtzEntrenamiento[0]);
  columnasNN := 0;
  SetLength(MtzNoNominal, 0, filas);

  for x := 0 to High(MtzEntrenamiento) - 1 do
  begin
    if MtzEntrenamiento[x, 0] = 0 then
    begin
      Inc(columnasNN);
      SetLength(MtzNoNominal, columnasNN, filas);

      for y := 0 to High(MtzEntrenamiento[0]) do
        MtzNoNominal[columnasNN - 1, y] := MtzEntrenamiento[x, y];
    end;
  end;

  //añado la columna de clases a la mtzNoNominal
  SetLength(MtzNoNominal, columnasNN + 1, filas);
  for y := 0 to High(MtzNoNominal[0]) do
  begin
    MtzNoNominal[High(MtzNoNominal), y] := MtzEntrenamiento[High(MtzEntrenamiento), y];
  end;
end;

//obtiene la media de atributo por clase de los datos no nominales de la matriz de entrenamiento
//calcula la media de cada atributo por cada clase que haya en el atributo
procedure TNaiveBayes.mediaNoNominal();
var
  x, y, i: integer;
  sumParcial: TMatriz;
begin
  SetLength(sumParcial, Length(MtzNoNominal), Length(clasesAux));
  //suma de cada atributo
  SetLength(contadorClase, Length(MtzNoNominal), Length(clasesAux));
  SetLength(MediaAC, Length(MtzNoNominal), Length(clasesAux));
  //media de cada atributo por clase

  // inicializar
  for x := 0 to High(MtzNoNominal) do
  begin
    for i := 0 to High(clasesAux) do
    begin
      sumParcial[x, i] := 0;
      contadorClase[x, i] := 0;
    end;
  end;

  for x := 0 to High(MtzNoNominal) do
  begin
    //cuantas clases hay por atributo
    for y := 1 to High(MtzNoNominal[0]) do
    begin
      for i := 0 to High(clasesAux) do
      begin
        if MtzNoNominal[High(MtzNoNominal), y] = clasesAux[i] then
        begin
          sumParcial[x, i] := sumParcial[x, i] + MtzNoNominal[x, y];
          contadorClase[x, i] := contadorClase[x, i] + 1;
        end;
      end;
    end;
  end;

  // calcular medias
  for x := 0 to High(MtzNoNominal) do
  begin
    for i := 0 to High(clasesAux) do
    begin
      if contadorClase[x, i] > 0 then
        MediaAC[x, i] := sumParcial[x, i] / contadorClase[x, i]
      else
        MediaAC[x, i] := 0;
    end;
  end;
end;

//obtiene la desviacion estandar atributo por clase de los datos no nominales de la matriz de entrenamiento
//obtiene la desviacion estandar de cada atributo por cada clase en ese atributo
procedure TNaiveBayes.desvStdNoNominal();
var
  x, y, i: integer;
  cuadrados: TMatriz;
begin
  SetLength(DesvStdAC, Length(MtzNoNominal), Length(clasesAux));
  SetLength(cuadrados, Length(MtzNoNominal), Length(clasesAux));
  //terminos cuadraticos de la formula

  // inicializar
  for x := 0 to High(DesvStdAC) do
  begin
    for i := 0 to High(clasesAux) do
    begin
      cuadrados[x, i] := 0;
      DesvStdAC[x, i] := 0;
    end;
  end;

  // acumular cuadrados por atributo y clase
  for x := 0 to High(MtzNoNominal) do
  begin
    for y := 1 to High(MtzNoNominal[0]) do
    begin
      for i := 0 to High(clasesAux) do
      begin
        if MtzNoNominal[High(MtzNoNominal), y] = clasesAux[i] then
        begin
          cuadrados[x, i] := cuadrados[x, i] + Sqr(MtzNoNominal[x, y] - MediaAC[x, i]);
        end;
      end;
    end;
  end;

  // calcular desviación estándar
  for x := 0 to High(MtzNoNominal) do
  begin
    for i := 0 to High(clasesAux) do
    begin
      if contadorClase[x, i] > 0 then
        DesvStdAC[x, i] := Sqrt(cuadrados[x, i] / contadorClase[x, i])
      else
        DesvStdAC[x, i] := 0;

      // evitar división entre cero en la densidad
      if DesvStdAC[x, i] = 0 then
        DesvStdAC[x, i] := 1E-6;
    end;
  end;
end;

//obtiene la densidad gaussiana de los elementos no nominales de la matriz de nuevo ejemplo
procedure Desnsidad(y: integer);
var
  x, i, j: integer;
  euler: double;
begin
  SetLength(FdeDensidad, Length(clasesAux));
  for i := 0 to High(clasesAux) do
    FdeDensidad[i] := 1;

  j := 0;
  //indice para recorrer las matrices de calculos ya que estas son de distinto tamaño a la de prueba
  for x := 0 to High(MtzPrueba) - 1 do
  begin
    if MtzPrueba[x, 0] = 0 then
    begin
      for i := 0 to High(clasesAux) do
      begin
        euler := Exp(-Sqr(MtzPrueba[x, y] - MediaAC[j, i]) /
          (2 * Sqr(DesvStdAC[j, i])));

        FdeDensidad[i] := FdeDensidad[i] *
          (1 / Sqrt(2 * Pi * Sqr(DesvStdAC[j, i]))) * euler;
      end;
      Inc(j);
    end;
  end;
end;

//calculos nominales
{-------------------------------------------------------------------------------------------------------------------------------------------}

//obtiene la probabilidad ErrorExito priori de cada clase distinta de la matriz de entrenamiento
//cuantos la probabilidad de cada clase en relacion ErrorExito la cantidad total de datos de la matriz
procedure TNaiveBayes.probClaseApriori();
var
  y, i: integer;
begin
  SetLength(probPrioriClase, Length(clasesAux));
  SetLength(contadorClaseTotal, Length(clasesAux));

  for i := 0 to High(clasesAux) do
  begin
    contadorClaseTotal[i] := 0;
    probPrioriClase[i] := 0;
  end;

  for y := 1 to High(MtzEntrenamiento[0]) do
  begin
    for i := 0 to High(clasesAux) do
    begin
      if MtzEntrenamiento[High(MtzEntrenamiento), y] = clasesAux[i] then
        Inc(contadorClaseTotal[i]);
    end;
  end;

  for i := 0 to High(clasesAux) do
    probPrioriClase[i] := contadorClaseTotal[i] / High(MtzEntrenamiento[0]);
end;

// crea una submatriz de la matriz de entrenamiento que contiene solo los datos nominales
procedure TNaiveBayes.registrosNominales();
var
  x, y, filas, columnasN: integer;
begin
  filas := Length(MtzEntrenamiento[0]);
  columnasN := 0;
  SetLength(MtzNominal, 0, filas);

  for x := 0 to High(MtzEntrenamiento) - 1 do
  begin
    if MtzEntrenamiento[x, 0] <> 0 then
    begin
      Inc(columnasN);
      SetLength(MtzNominal, columnasN, filas);
      for y := 0 to High(MtzEntrenamiento[0]) do
        MtzNominal[columnasN - 1, y] := MtzEntrenamiento[x, y];
    end;
  end;
end;

//obtiene los distintos datos unicos de la matriz nominal
procedure TNaiveBayes.datoUnicoClase();
var
  x, y, i, colMax: integer;
  contador: integer;
  datoRep: boolean;
  temp: array of array of double;
begin
  if (Length(MtzNominal) = 0) or (Length(MtzNominal[0]) = 0) then exit;

  SetLength(temp, Length(MtzNominal));
  //arreglo temporal para almacenar cada atributo distinto
  colMax := 0;                          //tamaño del atributo con mas datos unicos

  for x := 0 to High(MtzNominal) do
  begin
    SetLength(temp[x], 0);
    contador := 0;

    for y := 1 to High(MtzNominal[0]) do
    begin
      datoRep := False;

      for i := 0 to contador - 1 do
      begin
        if temp[x, i] = MtzNominal[x, y] then
        begin
          datoRep := True;
          Break;
        end;
      end;

      if not datoRep then
      begin
        SetLength(temp[x], contador + 1);
        temp[x, contador] := MtzNominal[x, y];
        Inc(contador);
      end;
    end;
    if contador > colMax then
      colMax := contador;
  end;

  SetLength(datosAux, Length(MtzNominal), colMax);

  for x := 0 to High(datosAux) do            //relleno de espacios vacios
    for i := 0 to High(datosAux[x]) do
      datosAux[x, i] := -1;

  for x := 0 to High(temp) do
    for i := 0 to High(temp[x]) do
      datosAux[x, i] := temp[x, i];
end;


// busca la posición del dato correspondiente dentro de la matriz de datos únicos
function buscarPosDato(atributo: integer; dato: double): integer;
var
  i: integer;
begin
  for i := 0 to High(datosAux[0]) do
  begin
    if datosAux[atributo, i] = dato then
    begin
      Result := i;
      Exit;
    end;
  end;
end;


// busca la posición de la clase correspondiente dentro del arreglo de clases únicas, retorna el indice correspondiente en clasesAux
function buscarPosClase(valorClase: double): integer;
var
  i: integer;
begin
  for i := 0 to High(clasesAux) do
  begin
    if clasesAux[i] = valorClase then
    begin
      Result := i;
      Exit;
    end;
  end;
end;


// creacion de cubo de frecuencia de datos nominales por cada clase
procedure TNaiveBayes.CrearCuboFrecuenciaNominal();
var
  x, y, z: integer;
  posDato, posClase: integer;
begin
  if (Length(MtzNominal) = 0) or (Length(MtzNominal[0]) = 0) then exit;
  if (Length(datosAux) = 0) or (Length(datosAux[0]) = 0) then exit;

  SetLength(cuboFrecuenciaNominal, Length(MtzNominal), Length(datosAux[0]),
    Length(clasesAux));
  // cubo[atributo nominal, dato único, clase]

  // inicializar cubo en 0
  for x := 0 to High(cuboFrecuenciaNominal) do
    for y := 0 to High(cuboFrecuenciaNominal[x]) do
      for z := 0 to High(cuboFrecuenciaNominal[x, y]) do
        cuboFrecuenciaNominal[x, y, z] := 0;

  // recorrer cada atributo nominal
  for x := 0 to High(MtzNominal) do
  begin
    for y := 1 to High(MtzNominal[0]) do
    begin
      //busca la posicion actual de la matriz nominal en la matriz de datos unicos
      posDato := buscarPosDato(x, MtzNominal[x, y]);
      //busca la clase correspondiente ese dato buscado
      posClase := buscarPosClase(clasesEntrenamiento[y - 1]);

      //aumeta el valor de la frecuencia en un en la posicion del dato encontrado
      cuboFrecuenciaNominal[x, posDato, posClase] :=
        cuboFrecuenciaNominal[x, posDato, posClase] + 1;
    end;
  end;
end;


//calculo del cubo de probabilidad de dato por clase
procedure TNaiveBayes.crearCuboProbNominal;
var
  x, y, z: integer;
  numDatosPosibles: integer;
begin
  if Length(cuboFrecuenciaNominal) = 0 then Exit;

  SetLength(cuboProbNominal, Length(cuboFrecuenciaNominal), Length(
    cuboFrecuenciaNominal[0]),
    Length(clasesAux));

  for x := 0 to High(cuboFrecuenciaNominal) do
  begin
    for y := 0 to High(cuboFrecuenciaNominal[x]) do
    begin
      for z := 0 to High(cuboFrecuenciaNominal[x, y]) do
      begin
        if datosAux[x, y] <> -1 then
        begin
          cuboProbNominal[x, y, z] :=
            cuboFrecuenciaNominal[x, y, z] / contadorClaseTotal[z];
        end
        else
          cuboProbNominal[x, y, z] := 0;
      end;
    end;
  end;
end;

//Calculos probabilisticos
{-------------------------------------------------------------------------------------------------------------------------------------------}

//realiza la multiplicatoria de las probabilidades nominales
function multNominal(y, posClase: integer): double;
var
  x, posDato: integer;
begin
  Result := 1;

  for x := 0 to High(MtzNominal) do
  begin
    posDato := buscarPosDato(x, MtzNominal[x, y]);

    Result := Result * cuboProbNominal[x, posDato, posClase];
  end;
end;


//realiza el calculo de la verosimilitud por registro
procedure CalcVerosimilitud(y: integer);
var
  i: integer;
  ProdNominal: double;
begin
  SetLength(Verosimilitud, Length(clasesAux));

  //calcula la parte numérica para el registro y
  Desnsidad(y);

  for i := 0 to High(clasesAux) do
  begin
    ProdNominal := multNominal(y, i);
    Verosimilitud[i] := FdeDensidad[i] * ProdNominal;
  end;
end;


//calcula la probabilidad posterior por registro
procedure ProbPost(y: integer);
var
  suma: double;
  x, i: integer;
begin
  SetLength(ProbPosterior, Length(clasesAux));
  SetLength(MtzProbPost, Length(clasesAux), Length(MtzPrueba[0]));
  suma := 0;

  CalcVerosimilitud(y);

  for i := 0 to High(clasesAux) do
  begin
    ProbPosterior[i] := probPrioriClase[i] * Verosimilitud[i];
  end;

  for i := 0 to High(clasesAux) do
  begin
    MtzProbPost[i, 0] := clasesAux[i];
    MtzProbPost[i, y] := ProbPosterior[i];
  end;
end;


//busca la clase con máxima probabilidad posterior
function maxProbPost: double;
var
  i, posMax: integer;
  maxVal: double;
begin
  posMax := 0;
  maxVal := ProbPosterior[0];

  for i := 0 to High(ProbPosterior) do
  begin
    if ProbPosterior[i] > maxVal then
    begin
      maxVal := ProbPosterior[i];
      posMax := i;
    end;
  end;

  Result := clasesAux[posMax];
end;

procedure TNaiveBayes.clasificar(y: integer);
begin
  SetLength(clasesClasf, High(MtzPrueba[0]));

  ProbPost(y);
  clasesClasf[y - 1] := maxProbPost;
end;

procedure TNaiveBayes.margenDeError();
var
  y, errores, aciertos, total: integer;
  porcentajeError, porcentajeAciertos: double;
begin
  errores := 0;

  for y := 0 to High(clasesClasf) do
  begin
    if clasesClasf[y] <> clasesMtzPrueba[y] then
      Inc(errores);
  end;

  total := length(clasesClasf);
  aciertos := total - errores;

  porcentajeError := errores / total;
  porcentajeAciertos := aciertos / total;

  displayMargen.Lines.Clear;

  displayMargen.Lines.Add('Errores: ' + IntToStr(errores));
  displayMargen.Lines.Add('Aciertos: ' + IntToStr(aciertos));
  displayMargen.Lines.Add('Total de ejemplos: ' + IntToStr(total));
  displayMargen.Lines.Add(Format('Porcentaje error: %.2f%%', [porcentajeError * 100]));
  displayMargen.Lines.Add(Format('Porcentaje aciertos: %.2f%%',
    [porcentajeAciertos * 100]));
end;

procedure TNaiveBayes.clasfNewExpClick(Sender: TObject);
var
  x, y: integer;
begin
  if (Length(MtzPrueba) = 0) or (Length(MtzPrueba[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz de prueba');
    Exit;
  end;

  SetLength(MtzEntrenamiento, Length(Mtz), Length(Mtz[0]));
  SetLength(clasesEntrenamiento, High(Mtz[0]));

  for x := 0 to High(Mtz) do
  begin
    for y := 0 to High(Mtz[0]) do
    begin
      MtzEntrenamiento[x, y] := Mtz[x, y];
    end;
  end;

  for y := 1 to High(clases) do
  begin
    clasesEntrenamiento[y - 1] := clases[y - 1];
  end;

  displayMts();

  //entrenamiento
  probClaseApriori;  //obtener las probabilidades de cada clase de la matriz de entrenamiento

  registrosNoNominales();  //crea una matriz de atributos no nominales
  mediaNoNominal;          //calcula la media de cada dato por clase en cada atributo
  desvStdNoNominal;        //calcula la desviacion de cada dato por clase en cada atributo

  registrosNominales();          //crea una matriz de atributos nominales
  datoUnicoClase;                //obtiene los distientos datos unicos por cada atributo
  crearCuboFrecuenciaNominal();
  //obtiene la frecuencia de cada dato unico por cada clase
  crearCuboProbNominal();        //calcula la probabilidad de cada dato unico

  // llama iterativamente las funciones y procedimietos necesarios para poder clasificar
  for y := 1 to High(MtzPrueba[0]) do
  begin
    clasificar(y);
  end;

  //prueba y error
  displayErrExct.ColCount := 2;
  displayErrExct.RowCount := Length(clasesMtzPrueba);

  for y := 0 to High(clasesMtzPrueba) do
  begin
    displayErrExct.Cells[0, y] := floatToStr(clasesMtzPrueba[y]);
    displayErrExct.Cells[1, y] := floatToStr(clasesClasf[y]);
  end;

  margenDeError();
  limpiarModelo();
end;

procedure TNaiveBayes.ArchivoClick(Sender: TObject);
begin

end;

//mostrar probabilidades a posterior
procedure TNaiveBayes.MatrizPruebaClick(Sender: TObject);
var
  x, y: integer;
begin
  if (Length(MtzProbPost) = 0) or (Length(MtzProbPost[0]) = 0) then
  begin
    ShowMessage('Es necesario clasificar la matriz de prueba');
    Exit;
  end;

  LabelMtzProb.Caption := 'Probabilidades a posterior de la fila: ' +
    IntToStr(MatrizPrueba.Row);

  displayProbsClass.ColCount := Length(clasesAux);
  displayProbsClass.RowCount := 2;

  for x := 0 to High(MtzProbPost) do
  begin
    displayProbsClass.Cells[x, 0] := floatToStr(clasesAux[x]);
    displayProbsClass.Cells[x, 1] := floatToStr(MtzProbPost[x, MatrizPrueba.Row]);
  end;

  GraficaBarrasProbs.Clear;

  for x := 0 to High(MtzProbPost) do
  begin
    GraficaBarrasProbs.AddXY(clasesAux[x], MtzProbPost[x, MatrizPrueba.Row]);
  end;
end;

//elementos de prueba
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TNaiveBayes.displayMts();
var
  x, y: integer;
begin
  if (Length(MtzPrueba) = 0) or (Length(MtzPrueba[0]) = 0) then
  begin
    ShowMessage('Es necesario abrir una matriz de prueba');
    Exit;
  end;

  // muestra matriz de entrenamiento
  MatrizEntrenamiento.ColCount := Length(MtzEntrenamiento);
  MatrizEntrenamiento.RowCount := Length(MtzEntrenamiento[0]);

  for x := 0 to High(MtzEntrenamiento) do
  begin
    for y := 0 to High(MtzEntrenamiento[0]) do
    begin
      MatrizEntrenamiento.Cells[x, y] := FloatToStr(MtzEntrenamiento[x, y]);
    end;
  end;

  // muestra matriz prueba
  MatrizPrueba.ColCount := Length(MtzPrueba);
  MatrizPrueba.RowCount := Length(MtzPrueba[0]);

  for x := 0 to High(MtzPrueba) do
  begin
    for y := 0 to High(MtzPrueba[0]) do
    begin
      MatrizPrueba.Cells[x, y] := floatToStr(MtzPrueba[x, y]);
    end;
  end;
end;

procedure TNaiveBayes.limpiarModelo();
begin
  SetLength(MtzPrueba, 0, 0);
  SetLength(MtzEntrenamiento, 0, 0);

  SetLength(probPrioriClase, 0);
  SetLength(ProbPosterior, 0);

  SetLength(MtzNoNominal, 0, 0);
  SetLength(MtzNominal, 0, 0);

  SetLength(MediaAC, 0, 0);
  SetLength(DesvStdAC, 0, 0);

  SetLength(FdeDensidad, 0);

  SetLength(datosAux, 0, 0);

  SetLength(cuboFrecuenciaNominal, 0, 0, 0);
  SetLength(cuboProbNominal, 0, 0, 0);

  SetLength(clasesClasf, 0);
end;

//elementos del nav menu
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TNaiveBayes.openMtzPClick(Sender: TObject);
var
  x, y: integer;
  alto, ancho, anchoAtributos: integer;
  Partes: array of string;
  Linea: string;
begin
  alto := 0;
  ancho := 0;

  if abrir.Execute then
  begin
    AssignFile(f, abrir.FileName);
    Reset(f);

    // contar filas y columnas
    while not EOF(f) do
    begin
      ReadLn(f, Linea);
      Inc(alto);

      ancho := 1;
      for x := 1 to Length(Linea) do
      begin
        if Linea[x] = ',' then
          Inc(ancho);
      end;
    end;

    CloseFile(f);

    anchoAtributos := ancho - 1;

    SetLength(MtzPrueba, anchoAtributos, alto);
    SetLength(clasesMtzPrueba, alto - 1);
    SetLength(Partes, ancho);

    Reset(f);

    y := 0;
    while not EOF(f) do
    begin
      ReadLn(f, Linea);
      Partes := Linea.Split([',']);

      for x := 0 to anchoAtributos - 1 do
      begin
        MtzPrueba[x, y] := StrToFloat(Partes[x]);

        if MtzPrueba[x, 0] <> Mtz[x, 0] then
        begin
          ShowMessage('Debe abrir una matriz cuyos atributos coincidan con los de la matriz de entrenamiento');
          CloseFile(f);
          Exit;
        end;
      end;

      //guarda la clase de la mzt de prueba
      if y > 0 then
        clasesMtzPrueba[y - 1] := StrToFloat(Partes[ancho - 1]);

      Inc(y);
    end;

    CloseFile(f);
  end;
end;

procedure TNaiveBayes.PrePoMenuClick(Sender: TObject);
begin
  NaiveBayes.hide;
  PreP.Show;
end;

procedure TNaiveBayes.DatosSinteticosMenuClick(Sender: TObject);
begin
  NaiveBayes.hide;
  DatosSint.Show;
end;

procedure TNaiveBayes.KfoldMenuClick(Sender: TObject);
begin
  NaiveBayes.hide;
  Kfold.Show;
end;

procedure TNaiveBayes.DIANAMenuClick(Sender: TObject);
begin
  NaiveBayes.hide;
  DIANA.Show;
end;

end.
