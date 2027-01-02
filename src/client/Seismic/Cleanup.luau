-- УБОРКА. Всё, что взял один удар (формы, линии, спрятанные блоки), записано здесь и отдаётся разом: прерванный или законченный удар ничего не оставляет
return function(Forms)
	local Cleanup = {}
	function Cleanup.new()
		local bag = { list = {}, back = {}, done = false }
		function bag:keep(h)
			table.insert(self.list, h)
			return h
		end
		function bag:undo(fn) -- что вернуть обратно
			table.insert(self.back, fn)
		end
		function bag:drop(h)
			local i = table.find(self.list, h)
			if i then
				self.list[i] = self.list[#self.list]
				self.list[#self.list] = nil
				Forms.give(h)
			end
		end
		function bag:clean()
			if self.done then
				return
			end
			self.done = true
			for _, h in self.list do
				Forms.give(h)
			end
			for _, fn in self.back do
				fn()
			end
			table.clear(self.list)
		end
		return bag
	end
	return Cleanup
end
