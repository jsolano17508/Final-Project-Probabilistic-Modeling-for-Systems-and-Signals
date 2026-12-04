%% 1. Importación de datos desde la misma carpeta del script
carpetaScript  = fileparts(mfilename('fullpath'));
archivoEntrada = fullfile(carpetaScript, 'Inventario_y_Caracterización_del_Arbolado_Urbano_del_Distrito_de_Cartagena_de_Indias_–_EPA_20261203.xlsx');

opts = detectImportOptions(archivoEntrada, 'Sheet', 'Data');
opts.VariableNamingRule = 'preserve';
T = readtable(archivoEntrada, opts);

nInicial = height(T);

%% 2. Normalización de texto en columnas categóricas (nativo y vectorizado)
colsCategoricas = { ...
    'Biotipo', ...
    'Nombre científico', ...
    'Familia', ...
    'Nombre común', ...
    'Tipo de área en donde se ubica el individuo:', ...
    'Vigor', ...
    'Estado de la copa', ...
    'Estado del fuste / estipe', ...
    'Estado de las raíces', ...
    'Operador', ...
    'categoria'};

conTilde = {'á','é','í','ó','ú','ü','ñ'};
sinTilde = {'a','e','i','o','u','u','n'};

for i = 1:numel(colsCategoricas)
    col = colsCategoricas{i};
    txt = strtrim(lower(string(T.(col))));
    txt(ismissing(txt)) = "";
    txt = replace(txt, conTilde, sinTilde);
    T.(col) = categorical(txt);
end

%% 3. Filtrado de valores atípicos: h en (0.0 m, 40.0 m]
h = T.('Altura total (en metros)');

idxNulos     = isnan(h);
idxMenorCero = ~idxNulos & (h <= 0.0);
idxMayor40   = ~idxNulos & (h > 40.0);
idxValidos   = ~idxNulos & (h > 0.0) & (h <= 40.0);

T_limpia = T(idxValidos, :);

%% 4. Registro de auditoría y exportación en la misma carpeta
nNulos     = sum(idxNulos);
nMenorCero = sum(idxMenorCero);
nMayor40   = sum(idxMayor40);
nExcluidos = nNulos + nMenorCero + nMayor40;
nFinal     = height(T_limpia);

fprintf('--- AUDITORÍA DE DEPURACIÓN ---\n');
fprintf('Registros iniciales:              %d\n', nInicial);
fprintf('Excluidos por valor nulo (NaN):   %d\n', nNulos);
fprintf('Excluidos por h <= 0.0 m:         %d\n', nMenorCero);
fprintf('Excluidos por h > 40.0 m:         %d\n', nMayor40);
fprintf('Total registros excluidos:        %d\n', nExcluidos);
fprintf('Registros válidos conservados:    %d\n', nFinal);

% Exportación a la misma carpeta donde está guardado el script
archivoCSV  = fullfile(carpetaScript, 'Inventario_Arbolado_Cartagena_Limpio.csv');
archivoXLSX = fullfile(carpetaScript, 'Inventario_Arbolado_Cartagena_Limpio.xlsx');

writetable(T_limpia, archivoCSV, 'Encoding', 'UTF-8');
writetable(T_limpia, archivoXLSX, 'Sheet', 'Data_Limpia');