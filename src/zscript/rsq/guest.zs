// A GUEST'S LAYERS (3.0.6.17, 2026-12-22): RSQ Avatar draws the body's forearms and upper arms as held layers, so they stay on the hands every frame.
// The engine asks the off-hand weapon where every layer goes that is not the ready weapon's (hw_weapon.cpp PreparePlayerSprites3D), and that is
// RSQ_Hands. So a layer from FIRST to LAST is passed to the guest: an event handler of another mod's, made from this class. Nobody signed up: the layer
// stays where it is, and nothing here costs anything but one comparison a layer.
class RSQ_LayerGuest : EventHandler
{
	const FIRST = 71270;
	const LAST = 71279;

	virtual ui Vector3, Vector3 Place(Weapon hands, int layer, double f) { return (0, 0, 0), (0, 0, 0); }

	// the guest, or null: looked for once by whoever asks
	static clearscope RSQ_LayerGuest Find()
	{
		for (int i = 0; i < AllClasses.Size(); i++)
		{
			let c = (class<RSQ_LayerGuest>)(AllClasses[i]);
			if (!c || c == 'RSQ_LayerGuest') continue;
			let g = RSQ_LayerGuest(EventHandler.Find(c));
			if (g) return g;
		}
		return null;
	}
}
