function guardar_json(archivo, S)
%GUARDAR_JSON Escribe S en JSON. Inf y NaN se escriben como null (nunca infinito ni texto).
S = limpiar(S);
txt = jsonencode(S);
fid = fopen(archivo, 'w'); fprintf(fid, '%s', txt); fclose(fid);
end

function v = limpiar(v)
if isstruct(v)
    for k = 1:numel(v)
        f = fieldnames(v);
        for i = 1:numel(f), v(k).(f{i}) = limpiar(v(k).(f{i})); end
    end
elseif iscell(v)
    for i = 1:numel(v), v{i} = limpiar(v{i}); end
elseif isnumeric(v) && ~isempty(v)
    v = double(v); v(~isfinite(v)) = NaN;          % jsonencode escribe NaN como null
end
end
