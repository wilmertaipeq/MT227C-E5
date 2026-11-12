function raiz = config_rutas()
%CONFIG_RUTAS Agrega al path el kit del curso (sin modificar) y las funciones del grupo.
raiz = fileparts(mfilename('fullpath'));
addpath(fullfile(raiz, 'kit'));
addpath(fullfile(raiz, 'src'));
addpath(raiz);
end
