unit Unit4;

//folds y indicesPorClase se leen por fila, columna

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Grids, Buttons,
  StdCtrls, Menus, Spin;

type

  { TKfold }
  TMatriz = array of array of double;
  TIntArray = array of integer;

  TKfold = class(TForm)
    BayesMenu: TMenuItem;
    DispMtzPrueba: TStringGrid;
    MainMenu: TMainMenu;
    KFolds: TSpinEdit;
    Test: TButton;
    DispMtzEnt: TStringGrid;
    vetanas: TMenuItem;
    LabelMtzEnt: TLabel;
    LabelMtzTest: TLabel;
    procedure BayesMenuClick(Sender: TObject);
    procedure DisplayMtz();
    procedure TestClick(Sender: TObject);
  private

  public

  end;

var
  Kfold: TKfold;
  k: integer;
  MtzAux: TMatriz;
  indicesPorClase, folds: array of TIntArray;
  //arreglo de arreglos dinamicos (matriz no rectangular)

implementation

{$R *.lfm}

{ TKfold }

uses unit1, unit3;

// busca la posición de la clase correspondiente dentro del arreglo de clases únicas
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

//guarda la posicion  de cada registro con respecto a su clase
//guarda las posiciones en base 0
procedure PosRegistrosPorClase();
var
  y, IdClase: integer;
begin
  //toma como altura el tamaño de clases unicas
  SetLength(indicesPorClase, Length(clasesAux));

  for y := 1 to High(Mtz[0]) do
  begin
    //obtiene a que clase pertenece cada dato
    IdClase := buscarPosClase(clases[y - 1]);

    //redimensionado de la segunda dimension (tantos datos como encuentre por cada clase)
    SetLength(indicesPorClase[IdClase], Length(indicesPorClase[IdClase]) + 1);
    //guarda los datos encontrados por cada clase
    indicesPorClase[IdClase, High(indicesPorClase[IdClase])] := y;
  end;
end;

procedure estratificado();
var
  c, j, foldDestino: integer;
begin
  //k altura
  SetLength(folds, k);

  //recorrer las clases(filas)
  for c := 0 to High(indicesPorClase) do
  begin
    //recorre los indices almacenados por clase
    for j := 0 to High(indicesPorClase[c]) do
    begin
      foldDestino := j mod k;

      //modulo retorna el indice del fold al que se le asignara el registro
      SetLength(folds[foldDestino], Length(folds[foldDestino]) + 1);
      folds[foldDestino, High(folds[foldDestino])] := indicesPorClase[c, j];
    end;
  end;
end;

procedure constMtzPrueba(foldPrueba: integer);
var
  x, y: integer;
  idFila: integer;
  sizePrueba: integer;
  idPrueba: integer;
begin
  //toma el alto de tantos registros haya en el fold de prueba
  sizePrueba := Length(folds[foldPrueba]);

  SetLength(MtzPrueba, Length(Mtz) - 1, sizePrueba + 1);
  // SetLength(clasesMtzPrueba, sizePrueba);

  for x := 0 to High(Mtz) - 1 do
    MtzPrueba[x, 0] := Mtz[x, 0];

  idPrueba := 1;

  //recorre los indices que hay en el pliegue de prueba
  for y := 0 to High(folds[foldPrueba]) do
  begin
    //obtiene los registros correspondientes al pliegue de prueba
    idFila := folds[foldPrueba, y];  //folds[foldPrueba][j] son los ids en el pliegue

    //rellena la matriz de prueba con los datos que hay en cada id almacenado en el fold de prueba
    for x := 0 to High(Mtz) - 1 do
    begin
      MtzPrueba[x, idPrueba] := Mtz[x, idFila];
    end;

    clasesMtzPrueba[idPrueba] := Mtz[High(Mtz), idFila];

    //aumenta el alto de la mtz de prueba
    Inc(idPrueba);
  end;
end;

procedure constMtzEntrenamiento(foldPrueba: integer);
var
  x, y, i: integer;
  idFila: integer;
  sizeEntrenamiento: integer;
  idEntrenamiento: integer;
begin
  sizeEntrenamiento := 0;

  //descarta el pliegue de prueba para obtener el alto de la mtz de entrenamiento
  for y := 0 to High(folds) do
    if y <> foldPrueba then
      sizeEntrenamiento := sizeEntrenamiento + Length(folds[y]);

  SetLength(MtzEntrenamiento, Length(Mtz), sizeEntrenamiento + 1);
  //SetLength(clasesEntrenamiento, sizeEntrenamiento);

  for x := 0 to High(Mtz) do
    MtzEntrenamiento[x, 0] := Mtz[x, 0];

  idEntrenamiento := 1;

  // recorre tantos pliegues haya
  for y := 0 to High(folds) do
  begin
    //descarta el pliegue de prueba
    if y <> foldPrueba then
    begin
      //recorre todos los registros almacenados en los pliegues validos
      for i := 0 to High(folds[y]) do
      begin
        //obtiene los registros correspondientes a los pliegues restantes
        idFila := folds[y, i];

        //rellena la matriz de prueba con los datos que hay en cada id almacenado en los folds restantes
        for x := 0 to High(Mtz) do
        begin
          MtzEntrenamiento[x, idEntrenamiento] := Mtz[x, idFila];
        end;

        clasesEntrenamiento[idFila] := Mtz[High(Mtz), idFila];

        //aumenta el alto de la mtz de entrenamiento
        Inc(idEntrenamiento);
      end;
    end;
  end;
end;

procedure TKfold.TestClick(Sender: TObject);
var
  x, y, i: integer;
begin
  k := KFolds.Value;
  if k = 0 then
  begin
    ShowMessage('Es necesario determinar un k mayor a 0');
    Exit;
  end;

  PosRegistrosPorClase;
  estratificado();

  for i := 0 to k - 1 do
  begin
    constMtzPrueba(i);
    constMtzEntrenamiento(i);

    {//entrenamiento
    NaiveBayes.probClaseApriori;
    //obtener las probabilidades de cada clase de la matriz de entrenamiento

    NaiveBayes.registrosNoNominales();  //crea una matriz de atributos no nominales
    NaiveBayes.mediaNoNominal;          //calcula la media de cada dato por clase en cada atributo
    NaiveBayes.desvStdNoNominal;        //calcula la desviacion de cada dato por clase en cada atributo

    NaiveBayes.registrosNominales();          //crea una matriz de atributos nominales
    NaiveBayes.datoUnicoClase;                //obtiene los distientos datos unicos por cada atributo
    NaiveBayes.crearCuboFrecuenciaNominal();
    //obtiene la frecuencia de cada dato unico por cada clase
    NaiveBayes.crearCuboProbNominal();        //calcula la probabilidad de cada dato unico

    // llama iterativamente las funciones y procedimietos necesarios para poder clasificar
    for y := 1 to High(MtzPrueba[0]) do
    begin
      NaiveBayes.clasificar(y);
    end;      }
  end;

  DisplayMtz;
end;

procedure TKfold.displayMtz();
var
  x, y: integer;
begin
  // muestra matriz de entrenamiento
  DispMtzEnt.ColCount := Length(MtzEntrenamiento);
  DispMtzEnt.RowCount := Length(MtzEntrenamiento[0]);

  for x := 0 to High(MtzEntrenamiento) do
  begin
    for y := 0 to High(MtzEntrenamiento[0]) do
    begin
      DispMtzEnt.Cells[x, y] := FloatToStr(MtzEntrenamiento[x, y]);
    end;
  end;

  // muestra matriz prueba
  DispMtzPrueba.ColCount := Length(MtzPrueba);
  DispMtzPrueba.RowCount := Length(MtzPrueba[0]);

  for x := 0 to High(MtzPrueba) do
  begin
    for y := 0 to High(MtzPrueba[0]) do
    begin
      DispMtzPrueba.Cells[x, y] := floatToStr(MtzPrueba[x, y]);
    end;
  end;

  {DisplayNaive.ColCount := 2;
  DisplayNaive.RowCount := Length(clasesMtzPrueba);

  for y := 0 to High(clasesMtzPrueba) do
  begin
    DisplayNaive.Cells[0, y] := floatToStr(clasesMtzPrueba[y]);
    DisplayNaive.Cells[1, y] := floatToStr(clasesClasf[y]);
  end;}
end;

procedure TKfold.BayesMenuClick(Sender: TObject);
begin
  NaiveBayes.Show;
  Kfold.Hide;
end;

end.
