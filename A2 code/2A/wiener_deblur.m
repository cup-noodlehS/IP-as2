function I_deblur = wiener_deblur(I,B,k)
 
if ( isa(I,'uint8') || isa(B,'uint8') )
  error('deblur: Image and blur data should be of type double.');
end

I = edgetaper(I,B);
Fi = fft2(I);

% ---------------------------------------------------------------------
% Wiener deconvolution in the frequency domain
% ---------------------------------------------------------------------
% 1. Zero pad B to the same size as I and compensate for delay
[rows, cols] = size(I);
[br, bc]     = size(B);

Bp = zeros(rows, cols);
Bp(1:br, 1:bc) = B;

% Shift PSF so that its centre is at (1,1) after padding
shift_r = -floor(br/2);
shift_c = -floor(bc/2);
Bp = circshift(Bp, [shift_r, shift_c]);

Fb = fft2(Bp);

% 2. Construct Wiener inverse filter (element‑wise operations)
%    Finv = (Fi ./ Fb) .* ( |Fb|.^2 ./ ( |Fb|.^2 + k ) )
Fb_mag2 = abs(Fb).^2;

% Avoid division by extremely small values
eps_val = 1e-12;
Fb_mag2 = max(Fb_mag2, eps_val);

% Numerically stable equivalent form
F_deblur = Fi .* conj(Fb) ./ (Fb_mag2 + k);

% 3. Transform back to spatial domain and keep real component
I_deblur = real(ifft2(F_deblur));

% 4. Clip to valid intensity range [0,1]
I_deblur = min(max(I_deblur, 0), 1);

return

