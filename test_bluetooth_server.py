import bluetooth
import time
import json

server_sock = bluetooth.BluetoothSocket(bluetooth.RFCOMM)
server_sock.bind(("", bluetooth.PORT_ANY))
server_sock.listen(1)

port = server_sock.getsockname()[1]

uuid = "94f39d29-7d6d-437d-973b-fba39e49d4ee"

bluetooth.advertise_service(server_sock, "SampleServer", service_id=uuid,
                            service_classes=[uuid, bluetooth.SERIAL_PORT_CLASS],
                            profiles=[bluetooth.SERIAL_PORT_PROFILE],
                            # protocols=[bluetooth.OBEX_UUID]
                            )

print("Waiting for connection on RFCOMM channel", port)

client_sock, client_info = server_sock.accept()
print("Accepted connection from", client_info)

try:
    while True:
        data = client_sock.recv(1024)
       # message = input("Send Android phone message: ")
      #  client_sock.send(message.encode())
       # if not data:
       #     break
        print("Received", data.decode().split(","))
        listConfig = data.decode().split(",")
        jsonList = {}
        jsonList["NumOfCameras"] = int(listConfig[0])
        jsonList["NumOfSolenoids"] = int(listConfig[1])
        jsonList["NumOfEthRelays"] = int(listConfig[2])
        if listConfig[3] == "True":
            jsonList["UseCamera"] = True
        else:
            jsonList["UseCamera"] = False
        jsonList["HeightFromGND"] = int(listConfig[4])    
        jsonFile = json.dumps(jsonList,indent=4)
        print(jsonFile)
        time.sleep(0.5)
except OSError:
    pass

print("Disconnected.")

client_sock.close()
server_sock.close()
print("All done.")
