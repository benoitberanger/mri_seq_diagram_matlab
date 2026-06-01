classdef annotation < mrisd.element
    
    properties (SetAccess = public)
        
        % visual
        color = struct(...
            'arrow'  , [0.7 0.7 0.7] ,... % light gray
            'vbar'   , [0.9 0.9 0.9]  ... % light gray
            )
        
    end % properties
    
    methods (Access = public)
        
        function self = make_empty(self)
            self.set_onset_and_duration(0,0);
            self.color.arrow = [1 1 1];
            self.color.vbar  = [1 1 1];
        end % fcn
        
    end % methods
    
end % classdef
