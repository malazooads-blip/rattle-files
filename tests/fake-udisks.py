"""Small private D-Bus service. Calls are recorded and never forwarded."""
from pathlib import Path
from gi.repository import Gio, GLib

base = Path('/fixture')
root = '/org/freedesktop/UDisks2'
service = 'org.freedesktop.UDisks2'
parent = root + '/block_devices/testdisk'
target = root + '/block_devices/test1'
sibling = root + '/block_devices/test2'
drive = root + '/drives/fixture'
V = GLib.Variant
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
def enabled(name):
    return (base / name).exists()
def block(name, size, kind='', label=''):
    return {service+'.Block': {
        'Device': V('ay', (name+'\0').encode()), 'IdType': V('s',kind),
        'IdLabel': V('s',label), 'Size': V('t',size), 'Drive': V('o',drive),
        'IdUsage': V('s', 'filesystem' if kind else ''),
        'IdUUID': V('s','replaced' if enabled('changed') else 'TEST-1234'),
        'HintSystem': V('b',enabled('system')), 'HintIgnore': V('b',False),
        'ReadOnly': V('b',enabled('readonly'))}}
def volume(name, label, mounted):
    info = block(name, 16*1024**3, 'vfat', label)
    info[service+'.Partition'] = {'Table': V('o',parent), 'UUID': V('s','TEST-PART'), 'Offset': V('t',1048576)}
    info[service+'.Filesystem'] = {'MountPoints': V('aay',[b'/fixture/USB-Test\0'] if mounted else [])}
    return info
def report():
    disk = block('/dev/testdisk', 32*1024**3)
    disk[service+'.PartitionTable'] = {'Type': V('s','gpt')}
    props = {k: V('b',True) for k in ('MediaAvailable','CanPowerOff','Ejectable')}
    props.update({'Removable': V('b',not enabled('internal')), 'Optical':V('b',False),
                  'TimeMediaDetected':V('t',34), 'Model': V('s','Test Drive')})
    extra = {}
    if enabled('inside'):
        # An internal disk with a system volume, a swap area and a locked one.
        inner = root + '/drives/inner'
        def fixed(name, size, usage, kind, label, mounts=None, part=True):
            info = block(name, size, kind, label)
            info[service+'.Block'].update({'Drive': V('o', inner), 'IdUsage': V('s', usage), 'HintSystem': V('b', True), 'ReadOnly': V('b', enabled('inner_readonly'))})
            if part: info[service+'.Partition'] = {'Table': V('o', root+'/block_devices/nvme0n1'), 'UUID': V('s', name), 'Offset': V('t', 0)}
            if mounts is not None: info[service+'.Filesystem'] = {'MountPoints': V('aay', mounts)}
            return info
        extra = {inner: {service+'.Drive': {'Model': V('s', 'Inner SSD'), 'Removable': V('b', False), 'MediaRemovable': V('b', False)}},
            root+'/block_devices/nvme0n1': fixed('/dev/nvme0n1', 512*1024**3, '', '', '', None, False),
            root+'/block_devices/nvme0n1p1': fixed('/dev/nvme0n1p1', 1024**3, 'other', 'swap', ''),
            root+'/block_devices/nvme0n1p2': fixed('/dev/nvme0n1p2', 300*1024**3, 'filesystem', 'btrfs', 'system', [b'/usr\0', b'/\0']),
            root+'/block_devices/nvme0n1p10': fixed('/dev/nvme0n1p10', 100*1024**3, 'crypto', 'crypto_LUKS', ''),
            root+'/block_devices/loop0': fixed('/dev/loop0', 1024, 'filesystem', 'squashfs', 'snap', [], False)}
    return {**extra, drive:{service+'.Drive':props},parent:disk,
            target:volume('/dev/test1','DEMO',enabled('mounted')),
            sibling:volume('/dev/test2','BACKUP',enabled('other'))}
def handle(conn, sender, path, interface, method, params, invocation):
    if method == 'GetManagedObjects':
        result = V('(a{oa{sa{sv}}})',(report(),))
    elif method == 'CanFormat':
        result = V('((bs))',((params.unpack()[0] in ('vfat','exfat','ntfs','ext4','btrfs'),''),))
    else:
        with (base/'operations').open('a') as log:
            print(path,method,params.unpack(),file=log,flush=True)
        if method == 'Unmount':
            if enabled('busy'):
                invocation.return_dbus_error(service+'.Error.DeviceBusy','Device is busy')
                return
            (base/'mounted').unlink(missing_ok=True)
            if enabled('replace_after_unmount'):
                (base/'changed').touch()
        result = V('()',())
    invocation.return_value(result)
def register(path, interface, methods):
    xml = '<node><interface name="'+interface+'">'
    for method, signature, reply in methods:
        xml += '<method name="'+method+'">'
        xml += ''.join('<arg direction="in" type="'+s+'"/>' for s in signature)
        if reply: xml += '<arg direction="out" type="'+reply+'"/>'
        xml += '</method>'
    info = Gio.DBusNodeInfo.new_for_xml(xml+'</interface></node>').interfaces[0]
    bus.register_object(path,info,handle)
register(root,'org.freedesktop.DBus.ObjectManager',[('GetManagedObjects',[],'a{oa{sa{sv}}}')])
register(root+'/Manager',service+'.Manager',[('CanFormat',['s'],'(bs)')])
register(target,service+'.Filesystem',[('Unmount',['a{sv}'],None),('SetLabel',['s','a{sv}'],None)])
register(target,service+'.Block',[('Format',['s','a{sv}'],None)])
register(drive,service+'.Drive',[('PowerOff',['a{sv}'],None),('Eject',['a{sv}'],None)])
Gio.bus_own_name_on_connection(bus,service,Gio.BusNameOwnerFlags.NONE,lambda *a:(base/'ready').touch(),None)
GLib.MainLoop().run()
