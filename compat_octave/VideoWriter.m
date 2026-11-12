classdef VideoWriter < handle
%VIDEOWRITER Sustituto mínimo de VideoWriter de MATLAB para GNU Octave (solo se agrega al path
%   en Octave; en MATLAB se usa el VideoWriter nativo). Guarda cada cuadro de getframe como imagen PPM
%   y al cerrar los une en un video H.264 con ffmpeg. Permite usar animar_qube del kit sin
%   modificarlo. Requiere ffmpeg en el PATH.
    properties
        FrameRate = 30;
        Filename = '';
        dir_tmp = '';
        n = 0;
    end
    methods
        function obj = VideoWriter(archivo, perfil) %#ok<INUSD>
            obj.Filename = archivo;
        end
        function open(obj)
            obj.dir_tmp = tempname(); mkdir(obj.dir_tmp); obj.n = 0;
        end
        function writeVideo(obj, F)
            obj.n = obj.n + 1;
            img = F.cdata;
            img = img(1:2*floor(end/2), 1:2*floor(end/2), :);    % dimensiones pares (H.264)
            fid = fopen(fullfile(obj.dir_tmp, sprintf('f%06d.ppm', obj.n)), 'w');   % PPM binario (sin Image IO)
            fprintf(fid, 'P6\n%d %d\n255\n', size(img, 2), size(img, 1));
            fwrite(fid, permute(uint8(img), [3 2 1]), 'uint8');
            fclose(fid);
        end
        function close(obj)
            cmd = sprintf('ffmpeg -y -loglevel error -framerate %g -i "%s" -c:v libx264 -preset veryfast -pix_fmt yuv420p "%s"', ...
                obj.FrameRate, fullfile(obj.dir_tmp, 'f%06d.ppm'), obj.Filename);
            st = system(cmd);
            if st ~= 0, warning('VideoWriter (Octave): ffmpeg falló'); end
            confirm_recursive_rmdir(false, 'local'); rmdir(obj.dir_tmp, 's');
        end
    end
end
