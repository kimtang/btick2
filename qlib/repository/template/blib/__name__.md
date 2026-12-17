# `%name%` (blib)

Plant-process behaviour plugin `%name%` (`blib/%name%/%name%.q`) attached to `.action.init`.

## Usage

Include `` `%name% `` in a process's `lib` list in `plant.json` (or load via `.import.require `%name%`).

## Testing

```bat
q qtx.q -repo %repo% -root blib -lib %name% test
```
