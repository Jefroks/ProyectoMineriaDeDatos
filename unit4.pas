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
    displayMargen: TMemo;
    LabelErrAcrt: TLabel;
    MainMenu: TMainMenu;
    KFolds: TSpinEdit;
    ClasfKFold: TButton;
    vetanas: TMenuItem;
    procedure BayesMenuClick(Sender: TObject);
    procedure ClasfKFoldClick(Sender: TObject);
  private

  public

  end;

var
  Kfold: TKfold;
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
  SetLength(indicesPorClase, 0, 0);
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

procedure estratificado(pliegues: integer);
var
  c, j, foldDestino: integer;
begin
  SetLength(folds, 0, 0);
  //k altura
  SetLength(folds, pliegues);

  //recorrer las clases(filas)
  for c := 0 to High(indicesPorClase) do
  begin
    //recorre los indices almacenados por clase
    for j := 0 to High(indicesPorClase[c]) do
    begin
      //modulo retorna el indice del fold al que se le asignara el registro
      foldDestino := j mod pliegues;

      SetLength(folds[foldDestino], Length(folds[foldDestino]) + 1);
      folds[foldDestino, High(folds[foldDestino])] := indicesPorClase[c, j];
    end;
  end;
end;

procedure constMtzPrueba(foldPrueba: integer);
var
  x, y: integer;
  posFila: integer;
  sizePrueba: integer;
  posPrueba: integer;
begin
  //toma el alto de tantos registros haya en el fold de prueba
  sizePrueba := Length(folds[foldPrueba]);

  SetLength(MtzPrueba, Length(Mtz) - 1, sizePrueba + 1);
  SetLength(clasesMtzPrueba, sizePrueba);

  for x := 0 to High(Mtz) - 1 do
    MtzPrueba[x, 0] := Mtz[x, 0];

  posPrueba := 1;

  //recorre los indices que hay en el pliegue de prueba
  for y := 0 to High(folds[foldPrueba]) do
  begin
    //obtiene los registros correspondientes al pliegue de prueba
    posFila := folds[foldPrueba, y];  //folds[foldPrueba][j] son los ids en el pliegue

    //rellena la matriz de prueba con los datos que hay en cada id almacenado en el fold de prueba
    for x := 0 to High(Mtz) - 1 do
    begin
      MtzPrueba[x, posPrueba] := Mtz[x, posFila];
    end;

    clasesMtzPrueba[posPrueba - 1] := Mtz[High(Mtz), posFila];

    //aumenta el alto de la mtz de prueba
    Inc(posPrueba);
  end;
end;

procedure constMtzEntrenamiento(foldPrueba: integer);
var
  x, y, i: integer;
  posFila: integer;
  sizeEntrenamiento: integer;
  altoEntrenamiento: integer;
begin
  sizeEntrenamiento := 0;

  //descarta el pliegue de prueba para obtener el alto de la mtz de entrenamiento
  for y := 0 to High(folds) do
    if y <> foldPrueba then
      sizeEntrenamiento := sizeEntrenamiento + Length(folds[y]);

  SetLength(MtzEntrenamiento, Length(Mtz), sizeEntrenamiento + 1);
  SetLength(clasesEntrenamiento, sizeEntrenamiento);

  for x := 0 to High(Mtz) do
    MtzEntrenamiento[x, 0] := Mtz[x, 0];

  altoEntrenamiento := 1;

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
        posFila := folds[y, i];

        //rellena la matriz de prueba con los datos que hay en cada id almacenado en los folds restantes
        for x := 0 to High(Mtz) do
        begin
          MtzEntrenamiento[x, altoEntrenamiento] := Mtz[x, posFila];
        end;

        clasesEntrenamiento[altoEntrenamiento - 1] := Mtz[High(Mtz), posFila];

        //aumenta el alto de la mtz de entrenamiento
        Inc(altoEntrenamiento);
      end;
    end;
  end;
end;

procedure TKfold.ClasfKFoldClick(Sender: TObject);
var
  y, i, k, totalP, totalE: integer;
  aciertosFold, erroresFold, aciertosTotales, erroresTotales: integer;
  promAciertos, promErrores: double;
begin
  k := KFolds.Value;
  if (k = 0) or (k = 1) then
  begin
    ShowMessage('Es necesario determinar un k mayor a 0');
    Exit;
  end;

  PosRegistrosPorClase;
  estratificado(k);

  aciertosTotales := 0;
  erroresTotales := 0;

  displayMargen.Lines.Clear;

  for i := 0 to k - 1 do
  begin
    totalP := 0;
    totalE := 0;

    aciertosFold := 0;
    erroresFold := 0;

    NaiveBayes.limpiarModelo();

    constMtzPrueba(i);
    constMtzEntrenamiento(i);

    //entrenamiento
    NaiveBayes.probClaseApriori;

    NaiveBayes.registrosNoNominales();
    NaiveBayes.mediaNoNominal;
    NaiveBayes.desvStdNoNominal;

    NaiveBayes.registrosNominales();
    NaiveBayes.datoUnicoClase;
    NaiveBayes.crearCuboFrecuenciaNominal();
    NaiveBayes.crearCuboProbNominal();

    for y := 1 to High(MtzPrueba[0]) do
    begin
      NaiveBayes.clasificar(y);

      if clasesClasf[y - 1] = clasesMtzPrueba[y - 1] then
        Inc(aciertosFold)
      else
        Inc(erroresFold);
    end;

    totalP := High(MtzPrueba[0]);
    totalE := High(MtzEntrenamiento[0]);

    displayMargen.Lines.Add('Tamaño de entrenamiento ' + IntToStr(i + 1) +
      ': ' + IntToStr(totalE));
    displayMargen.Lines.Add('Tamaño de prueba ' + IntToStr(i + 1) +
      ': ' + IntToStr(TotalP));
    displayMargen.Lines.Add('Errores en el fold ' + IntToStr(i + 1) +
      ': ' + IntToStr(erroresFold));
    displayMargen.Lines.Add('Aciertos en el fold ' + IntToStr(i + 1) +
      ': ' + IntToStr(aciertosFold));

    displayMargen.Lines.Add('');

    aciertosTotales := aciertosTotales + aciertosFold;
    erroresTotales := erroresTotales + erroresFold;
  end;

  promAciertos := aciertosTotales / (aciertosTotales + erroresTotales);
  promErrores := erroresTotales / (aciertosTotales + erroresTotales);

  displayMargen.Lines.Add('Errores totales: ' + IntToStr(erroresTotales));
  displayMargen.Lines.Add('Aciertos totales: ' + IntToStr(aciertosTotales));
  displayMargen.Lines.Add(Format('Porcentaje error: %.2f%%', [promErrores * 100]));
  displayMargen.Lines.Add(Format('Porcentaje aciertos: %.2f%%', [promAciertos * 100]));
end;

//elementos del nav menu
{-------------------------------------------------------------------------------------------------------------------------------------------}
procedure TKfold.BayesMenuClick(Sender: TObject);
begin
  Kfold.Hide;
  NaiveBayes.Show;
end;

end.
