classdef echo < mrisd.element
    
    properties (SetAccess = public)
        
        asymmetry double = 0.5 % from 0 to 1, with 0.5 is symetric echo
        
        % visual
        color            = 'blue' % can be char or a vect3
        n_lob     double = 10;    % integer values, { 0 (no lob), 1, 2, 3, ...}
        n_points  double = 1000   % definition of the sin wave with exponential envelope
        lob_decay double = 2;     % lob number with half the height
        
    end % properties
    
    methods (Access = public)
        
        function self = set_using_ADC(self, ADC)
            self.duration = ADC.duration;
            self.onset    = ADC.onset;
            self.middle   = ADC.middle;
            self.offset   = ADC.offset;
        end
        
        function self = set_asymmetry(self, value)
            self.asymmetry = value;
        end
        function self = set_n_lob(self, value)
            self.n_lob = value;
        end
        function self = set_n_points(self, value)
            self.n_points = value;
        end
        function self = set_lob_decay(self, value)
            self.lob_decay = value;
        end
        
    end % methods
    
end % classdef
